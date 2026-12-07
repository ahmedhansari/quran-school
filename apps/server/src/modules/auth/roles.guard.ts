import { type CanActivate, type ExecutionContext, Injectable } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { AppError } from '../../common/errors/app-error.js';
import { ROLES } from './roles.decorator.js';

@Injectable()
export class RolesGuard implements CanActivate {
  constructor(private readonly reflector: Reflector) {}

  canActivate(context: ExecutionContext): boolean {
    const roles = this.reflector.getAllAndOverride<string[] | undefined>(ROLES, [context.getHandler(), context.getClass()]);
    if (!roles?.length) return true;
    const req = context.switchToHttp().getRequest();
    const user = req.user;
    const ok =
      user?.isPlatformAdmin ||
      user?.memberships?.some((m: { school_id: string; role: string }) => m.school_id === req.schoolId && roles.includes(m.role));
    if (!ok) throw new AppError(403, 'FORBIDDEN', 'Your role does not allow this action');
    return true;
  }
}
