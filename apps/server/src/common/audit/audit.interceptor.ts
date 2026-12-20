import { type CallHandler, type ExecutionContext, Injectable, type NestInterceptor } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { Observable } from 'rxjs';
import { mergeMap } from 'rxjs/operators';
import { PrismaService } from '../prisma/prisma.service.js';
import { AUDIT_ACTION } from './audited.decorator.js';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

@Injectable()
export class AuditInterceptor implements NestInterceptor {
  constructor(
    private readonly reflector: Reflector,
    private readonly prisma: PrismaService,
  ) {}

  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    const action = this.reflector.get<string>(AUDIT_ACTION, context.getHandler());
    const req = context.switchToHttp().getRequest();
    // Audit only calls that succeeded; the row is written before the response is sent.
    return next.handle().pipe(
      mergeMap(async (value) => {
        if (action && req.user) {
          const id = req.params?.id;
          const data = {
            actor_user_id: req.user.id,
            action,
            entity_type: action.split('.')[0],
            entity_id: typeof id === 'string' && UUID.test(id) ? id : null,
            ip: req.ip ?? null,
            device_id: (req.headers['x-device-id'] as string | undefined) ?? null,
          };
          if (req.schoolId) {
            await this.prisma.withSchool(req.schoolId, (tx) =>
              tx.auditLog.create({ data: { ...data, school_id: req.schoolId } }),
            );
          } else {
            // createMany returns no row: the SELECT policy hides rows without a school.
            await this.prisma.client.auditLog.createMany({ data: [data] });
          }
        }
        return value;
      }),
    );
  }
}
