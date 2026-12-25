import { Router } from 'express';
import { prisma } from '../lib/prisma.ts';
import { ApiError, ok } from '../lib/http.ts';
import { requireRole, type AuthUser } from '../middleware/auth.ts';
import { idSchema } from './products.ts';

export const wishlist = Router();
wishlist.use(requireRole('customer'));

// GET /api/v1/wishlist
wishlist.get('/', async (_req, res) => {
  const { id } = res.locals.user as AuthUser;
  const items = await prisma.wishlist_items.findMany({
    where: { user_id: id, products: { status: 'active' } },
    orderBy: { created_at: 'desc' },
    select: { created_at: true, products: { select: { id: true, name: true, slug: true, base_price: true } } },
  });
  ok(res, items);
});

// PUT /api/v1/wishlist/:productId (safe to repeat)
wishlist.put('/:productId', async (req, res) => {
  const { id } = res.locals.user as AuthUser;
  const product_id = idSchema.parse(req.params.productId);
  const found = await prisma.products.findFirst({ where: { id: product_id, status: 'active' }, select: { id: true } });
  if (!found) throw new ApiError(404, 'NOT_FOUND', 'Product not found');
  await prisma.wishlist_items.createMany({ data: [{ user_id: id, product_id }], skipDuplicates: true });
  ok(res, { productId: product_id });
});

// DELETE /api/v1/wishlist/:productId
wishlist.delete('/:productId', async (req, res) => {
  const { id } = res.locals.user as AuthUser;
  const product_id = idSchema.parse(req.params.productId);
  await prisma.wishlist_items.deleteMany({ where: { user_id: id, product_id } });
  ok(res, { productId: product_id });
});
