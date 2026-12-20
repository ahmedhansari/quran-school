import { type ArgumentsHost, Catch, type ExceptionFilter, HttpException, Logger } from '@nestjs/common';
import { reportError } from '../telemetry/report.js';
import { AppError, type ErrorCode } from './app-error.js';

const BY_STATUS: Record<number, ErrorCode> = {
  400: 'BAD_REQUEST', 401: 'UNAUTHENTICATED', 403: 'FORBIDDEN', 404: 'NOT_FOUND',
  409: 'CONFLICT', 422: 'VALIDATION_FAILED', 426: 'APP_UPDATE_REQUIRED', 429: 'RATE_LIMITED',
};

/** Every error leaves the API as { error: { code, message, details? } }; internals never leak. */
@Catch()
export class AllExceptionsFilter implements ExceptionFilter {
  private readonly log = new Logger('Exceptions');

  catch(exception: unknown, host: ArgumentsHost) {
    const res = host.switchToHttp().getResponse();
    let status = 500;
    let code: ErrorCode = 'INTERNAL_ERROR';
    let message = 'Internal server error';
    let details: unknown[] | undefined;

    if (exception instanceof AppError) {
      status = exception.getStatus();
      ({ code, message, details } = exception);
    } else if (exception instanceof HttpException) {
      status = exception.getStatus();
      code = BY_STATUS[status] ?? 'BAD_REQUEST';
      const body = exception.getResponse();
      const raw = typeof body === 'string' ? body : (body as { message?: unknown }).message;
      if (Array.isArray(raw)) {
        message = 'Validation failed';
        details = raw;
      } else if (typeof raw === 'string') {
        message = raw;
      } else {
        message = exception.message;
      }
    } else {
      reportError(exception);
      this.log.error(exception instanceof Error ? (exception.stack ?? exception.message) : String(exception));
    }
    res.status(status).json({ error: { code, message, ...(details ? { details } : {}) } });
  }
}
