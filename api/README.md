# Fitora API (Express + Prisma 7 + Supabase)

Needs Node.js 22+.

## Setup (tables already created in Supabase)
For a database where `0001_init/migration.sql` (or the earlier `001_initial_schema.sql`) was run unchanged.

1. In Supabase open **Connect** and copy the **Transaction pooler** (6543) and **Session pooler** (5432) strings.
2. `cp .env.example .env` and paste them as DATABASE_URL and DIRECT_URL.
3. `npm install`
4. `npm run db:baseline`  (records that the tables exist; run once)
5. `npm run db:deploy`    (turns on Row Level Security; run once)
6. `npm run db:generate`
7. `npm run dev`, then open http://localhost:4000/api/v1/products

Teammates sharing this database skip steps 4 and 5.

**Empty database instead:** skip step 4.
**Your own or changed tables:** skip steps 4 and 5, run `npx prisma db pull`, then
`npm run db:generate` and `npm run typecheck`, and update the routes to match.
`db pull` overwrites `prisma/schema.prisma`.

## Endpoints (base /api/v1)
Success: `{success:true,data,meta}`. Error: `{success:false,error:{code,message,details}}`.
IDs and money are strings.

| Method and path | Access | Input | Errors |
| --- | --- | --- | --- |
| GET /products | public | q, categoryId, minPrice, maxPrice, page, limit | 400 |
| GET /products/:id | public | | 400, 404 |
| POST /products | seller, admin | categoryId, name, slug, description?, basePrice | 400, 401, 403, 409 |
| GET /wishlist | customer | | 401, 403 |
| PUT /wishlist/:productId | customer | | 400, 401, 403, 404 |
| DELETE /wishlist/:productId | customer | | 400, 401, 403 |

Protected routes return 401 until authentication is added (see src/middleware/auth.ts).

## Changing the database
1. Edit `prisma/schema.prisma`.
2. `npx prisma migrate dev --create-only --name what_changed` against your own dev project, never the shared one.
3. **Read the SQL.** Prisma cannot express the CHECKs, triggers, partial indexes and generated
   search column, so remove any statement that drops or alters them. Enable RLS on new tables.
4. `npx prisma migrate dev`, then `npm run db:generate`, then commit.
