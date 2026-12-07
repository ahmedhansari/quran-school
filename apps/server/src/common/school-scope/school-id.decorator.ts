import { createParamDecorator, type ExecutionContext } from '@nestjs/common';

/** The school id that SchoolScopeGuard validated for this request. */
export const SchoolId = createParamDecorator(
  (_data: unknown, ctx: ExecutionContext): string => ctx.switchToHttp().getRequest().schoolId,
);
