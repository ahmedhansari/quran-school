import { type CanActivate, type ExecutionContext, Injectable } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { REQUIRED_FEATURE } from './require-feature.decorator.js';

@Injectable()
export class FeatureGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly prisma: PrismaService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const feature = this.reflector.getAllAndOverride<string | undefined>(REQUIRED_FEATURE, [context.getHandler(), context.getClass()]);
    if (!feature) return true;
    const schoolId: string | undefined = context.switchToHttp().getRequest().schoolId;
    const disabled = () => new AppError(403, 'FEATURE_DISABLED', 'This module is not enabled for your school');
    if (!schoolId) throw disabled(); // fail closed when no school was resolved
    const flag = await this.prisma.withSchool(schoolId, (tx) =>
      tx.featureFlag.findUnique({ where: { school_id_feature: { school_id: schoolId, feature } } }),
    );
    if (!flag?.enabled) throw disabled();
    return true;
  }
}
