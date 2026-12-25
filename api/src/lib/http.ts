import type { Response } from 'express';

export class ApiError extends Error {
  status: number;
  code: string;
  constructor(status: number, code: string, message: string) {
    super(message);
    this.status = status;
    this.code = code;
  }
}
export const ok = (res: Response, data: unknown, meta: object = {}, status = 200) =>
  res.status(status).json({ success: true, data, meta });
