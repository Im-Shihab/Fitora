import express, { type ErrorRequestHandler } from 'express';
import { z } from 'zod';
import { ApiError } from './lib/http.ts';
import { products } from './routes/products.ts';
import { wishlist } from './routes/wishlist.ts';

export const app = express();
// ids are BigInt, which JSON cannot serialize: send them as strings.
app.set('json replacer', (_k: string, v: unknown) => (typeof v === 'bigint' ? v.toString() : v));
app.use(express.json({ limit: '100kb' }));
// Developer 4: mount the authentication middleware here.
app.use('/api/v1/products', products);
app.use('/api/v1/wishlist', wishlist);
app.get('/api/v1', (_req, res) => {
  res.json({ success: true, data: { status: 'ok' }, meta: {} });
});
app.use(() => { throw new ApiError(404, 'NOT_FOUND', 'Route not found'); });
const onError: ErrorRequestHandler = (err, _req, res, _next) => {
  let status = 500, code = 'INTERNAL', message = 'Something went wrong', details: unknown[] = [];
  if (err instanceof ApiError) ({ status, code, message } = err);
  else if (err instanceof z.ZodError) {
    status = 400; code = 'VALIDATION'; message = 'Invalid input'; details = err.issues;
  } else if (err.code === 'P2002') { status = 409; code = 'CONFLICT'; message = 'Already exists'; }
  else if (err.code === 'P2003') { status = 400; code = 'BAD_REFERENCE'; message = 'Related record not found'; }
  else if (err.type === 'entity.parse.failed') { status = 400; code = 'BAD_JSON'; message = 'Malformed JSON'; }
  else console.error(err);
  res.status(status).json({ success: false, error: { code, message, details } });
};
app.use(onError);
