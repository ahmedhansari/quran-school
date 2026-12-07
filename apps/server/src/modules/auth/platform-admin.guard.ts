import { type CanActivate, type ExecutionContext, Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';

/** Platform-level actions (no school in scope): only a platform admin passes. */
@Injectable()
export class PlatformAdminGuard implements CanActivate {
  canActivate(context: ExecutionContext): boolean {
    const req = context.switchToHttp().getRequest();
    if (!req.user?.isPlatformAdmin) throw new AppError(403, 'FORBIDDEN', 'Platform admin only');
    return true;
  }
}
