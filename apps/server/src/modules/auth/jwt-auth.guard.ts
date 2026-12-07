import { type CanActivate, type ExecutionContext, Injectable } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { AuthService } from './auth.service.js';
import { IS_PUBLIC } from './public.decorator.js';
import { TokenService } from './token.service.js';

/** Global guard: validates the Bearer token and fills `req.user` for SchoolScopeGuard and handlers. */
@Injectable()
export class JwtAuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly tokens: TokenService,
    private readonly prisma: PrismaService,
    private readonly auth: AuthService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    if (this.reflector.getAllAndOverride<boolean>(IS_PUBLIC, [context.getHandler(), context.getClass()])) return true;
    const req = context.switchToHttp().getRequest();
    const unauthenticated = () => new AppError(401, 'UNAUTHENTICATED', 'Sign in required');

    const header: string | undefined = req.headers.authorization;
    if (!header?.startsWith('Bearer ')) throw unauthenticated();
    let sub: string;
    try {
      ({ sub } = await this.tokens.verifyAccess(header.slice(7)));
    } catch {
      throw unauthenticated();
    }
    const user = await this.prisma.client.user.findUnique({ where: { id: sub } });
    if (!user) throw unauthenticated();
    const memberships = await this.auth.memberships(user.id);
    const authUser: AuthUser = {
      id: user.id,
      isPlatformAdmin: user.is_platform_admin,
      memberships: memberships.map((m) => ({ school_id: m.school_id, role: m.role })),
    };
    req.user = authUser;
    req.userRecord = user;
    return true;
  }
}
