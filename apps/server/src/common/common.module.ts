import { type DynamicModule, Module, ValidationPipe } from '@nestjs/common';
import { ValidationError } from 'class-validator';
import { APP_FILTER, APP_GUARD, APP_PIPE } from '@nestjs/core';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import { AppVersionGuard, MIN_APP_VERSION } from './app-version/app-version.guard.js';
import { AuditInterceptor } from './audit/audit.interceptor.js';
import { AppError } from './errors/app-error.js';
import { AllExceptionsFilter } from './errors/all-exceptions.filter.js';

export interface CommonOptions {
  ipLimit?: number;
  userLimit?: number;
  minAppVersion?: string;
}

/** Unified errors, app-version gate, rate limiting (per IP and per user), audit interceptor. */
@Module({})
export class CommonModule {
  static forRoot(opts: CommonOptions = {}): DynamicModule {
    const ipLimit = opts.ipLimit ?? Number(process.env.RATE_LIMIT_IP ?? 300);
    const userLimit = opts.userLimit ?? Number(process.env.RATE_LIMIT_USER ?? 120);
    const min = opts.minAppVersion ?? process.env.MIN_SUPPORTED_APP_VERSION ?? '0.0.0';
    return {
      module: CommonModule,
      imports: [
        ThrottlerModule.forRoot({
          errorMessage: 'Too many requests',
          throttlers: [
            { name: 'ip', ttl: 60_000, limit: ipLimit, getTracker: (req) => `ip:${req.ip}` },
            {
              name: 'user',
              ttl: 60_000,
              limit: userLimit,
              getTracker: (req) => (req.user?.id ? `user:${req.user.id}` : `ip:${req.ip}`),
            },
          ],
        }),
      ],
      providers: [
        { provide: MIN_APP_VERSION, useValue: min },
        { provide: APP_FILTER, useClass: AllExceptionsFilter },
        {
          provide: APP_PIPE,
          useValue: new ValidationPipe({
            whitelist: true,
            transform: true,
            exceptionFactory: (errors: ValidationError[]) =>
              new AppError(
                422,
                'VALIDATION_FAILED',
                'Validation failed',
                errors.flatMap((e) => Object.values(e.constraints ?? {}).map((issue) => ({ field: e.property, issue }))),
              ),
          }),
        },
        { provide: APP_GUARD, useClass: AppVersionGuard },
        { provide: APP_GUARD, useClass: ThrottlerGuard },
        AuditInterceptor,
      ],
      exports: [AuditInterceptor],
    };
  }
}
