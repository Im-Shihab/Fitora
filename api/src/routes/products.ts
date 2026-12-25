import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../lib/prisma.ts';
import { ApiError, ok } from '../lib/http.ts';
import { requireRole, type AuthUser } from '../middleware/auth.ts';

export const products = Router();
export const idSchema = z.string().regex(/^[1-9]\d{0,17}$/).transform((v) => BigInt(v));

const listQuery = z.object({
  q: z.string().trim().min(1).max(100).optional(),
  categoryId: idSchema.optional(),
  minPrice: z.coerce.number().min(0).optional(),
  maxPrice: z.coerce.number().min(0).optional(),
  page: z.coerce.number().int().min(1).max(1000).default(1),
  limit: z.coerce.number().int().min(1).max(50).default(20),
});

// GET /api/v1/products
products.get('/', async (req, res) => {
  const { q, categoryId, minPrice, maxPrice, page, limit } = listQuery.parse(req.query);
  const where = {
    status: 'active' as const,
    category_id: categoryId,
    base_price: { gte: minPrice, lte: maxPrice },
    name: q ? { contains: q, mode: 'insensitive' as const } : undefined, // uses trigram index
  };
  const [items, total] = await prisma.$transaction([
    prisma.products.findMany({
      where,
      select: {
        id: true, name: true, slug: true, base_price: true,
        product_images: { take: 1, orderBy: { position: 'asc' }, select: { url: true } },
      },
      orderBy: [{ created_at: 'desc' }, { id: 'desc' }],
      skip: (page - 1) * limit,
      take: limit,
    }),
    prisma.products.count({ where }),
  ]);
  ok(res, items, { page, limit, total });
});

// GET /api/v1/products/:id
products.get('/:id', async (req, res) => {
  const product = await prisma.products.findFirst({
    where: { id: idSchema.parse(req.params.id), status: 'active' },
    omit: { seller_id: true },
    include: { product_variants: true, product_images: true, product_models: true },
  });
  if (!product) throw new ApiError(404, 'NOT_FOUND', 'Product not found');
  ok(res, product);
});

const createBody = z.strictObject({
  categoryId: idSchema,
  name: z.string().trim().min(2).max(150),
  slug: z.string().max(160).regex(/^[a-z0-9]+(-[a-z0-9]+)*$/),
  description: z.string().max(5000).default(''),
  basePrice: z.number().min(0).max(9_999_999).multipleOf(0.01),
});

// POST /api/v1/products (seller or admin). Created as draft.
products.post('/', requireRole('seller', 'admin'), async (req, res) => {
  const body = createBody.parse(req.body);
  const user = res.locals.user as AuthUser;
  const product = await prisma.products.create({
    data: {
      seller_id: user.id, // from auth, never from the request body
      category_id: body.categoryId,
      name: body.name,
      slug: body.slug,
      description: body.description,
      base_price: body.basePrice,
    },
  });
  ok(res, product, {}, 201);
});
