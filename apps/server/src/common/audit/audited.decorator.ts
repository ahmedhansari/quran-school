import { applyDecorators, SetMetadata, UseInterceptors } from '@nestjs/common';
import { AuditInterceptor } from './audit.interceptor.js';

export const AUDIT_ACTION = 'audit:action';

/** Records a successful call in audit_log, e.g. @Audited('student.read'). */
export const Audited = (action: string) =>
  applyDecorators(SetMetadata(AUDIT_ACTION, action), UseInterceptors(AuditInterceptor));
