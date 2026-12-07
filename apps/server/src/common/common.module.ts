import { type DynamicModule, Module } from '@nestjs/common';
import { APP_FILTER, APP_GUARD } from '@nestjs/core';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import { AppVersionGuard, MIN_APP_VERSION } from './app-version/app-version.guard.js';
import { AuditInterceptor } from './audit/audit.interceptor.js';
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
        { provide: APP_GUARD, useClass: AppVersionGuard },
        { provide: APP_GUARD, useClass: ThrottlerGuard },
        AuditInterceptor,
      ],
      exports: [AuditInterceptor],
    };
  }
}
