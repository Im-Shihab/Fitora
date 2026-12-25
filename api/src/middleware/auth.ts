import type { Request, Response, NextFunction } from 'express';
import { ApiError } from '../lib/http.ts';

export type AuthUser = { id: bigint; role: 'customer' | 'seller' | 'admin' };

// Developer 4: verify the session/token BEFORE these guards and set res.locals.user.
// Until then every protected route answers 401. That is intentional.
export const requireRole = (...roles: AuthUser['role'][]) =>
  (_req: Request, res: Response, next: NextFunction) => {
    const user = res.locals.user as AuthUser | undefined;
    if (!user) throw new ApiError(401, 'UNAUTHENTICATED', 'Sign in required');
    if (!roles.includes(user.role)) throw new ApiError(403, 'FORBIDDEN', 'Not allowed');
    next();
  };
