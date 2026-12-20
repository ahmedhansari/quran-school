import { HttpException } from '@nestjs/common';

export type ErrorCode =
  | 'UNAUTHENTICATED' | 'FORBIDDEN' | 'FEATURE_DISABLED' | 'SCHOOL_SUSPENDED'
  | 'NOT_FOUND' | 'CONFLICT' | 'VALIDATION_FAILED' | 'APP_UPDATE_REQUIRED'
  | 'RATE_LIMITED' | 'INTERNAL_ERROR' | 'BAD_REQUEST' | (string & {});

/** Throw this for any error with a specific code from contracts/api.md. */
export class AppError extends HttpException {
  constructor(
    status: number,
    readonly code: ErrorCode,
    message: string,
    readonly details?: unknown[],
  ) {
    super({ code, message, details }, status);
  }
}
