import { AppError } from '../errors/app-error.js';
import {
  type CanActivate,
  type ExecutionContext,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export interface AuthUser {
  id: string;
  isPlatformAdmin: boolean;
  memberships: { school_id: string; role: string }[];
}

/**
 * Resolves the school from `X-School-Id` and checks the caller's membership.
 * Not a member (or no such school) => 404, never 403: we do not reveal that a school exists.
 * `req.user` is filled by the auth module (T031).
 */
@Injectable()
export class SchoolScopeGuard implements CanActivate {
  canActivate(context: ExecutionContext): boolean {
    const req = context.switchToHttp().getRequest();
    const user: AuthUser | undefined = req.user;
    if (!user) throw new UnauthorizedException();

    const schoolId = req.headers['x-school-id'];
    if (typeof schoolId !== 'string' || !UUID.test(schoolId)) {
      throw new AppError(422, 'VALIDATION_FAILED', 'X-School-Id header must be a UUID');
    }
    const isMember = user.memberships.some((m) => m.school_id === schoolId);
    if (!isMember && !user.isPlatformAdmin) throw new NotFoundException();

    req.schoolId = schoolId.toLowerCase();
    return true;
  }
}
