import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { isKnownFeature } from './features.js';

@Injectable()
export class FeatureFlagsService {
  constructor(private readonly prisma: PrismaService) {}

  async set(schoolId: string, feature: string, enabled: boolean, actorId: string) {
    if (!isKnownFeature(feature)) throw new AppError(422, 'VALIDATION_FAILED', 'Unknown feature', [{ field: 'feature', issue: 'unknown' }]);
    return this.prisma.withSchool(schoolId, async (tx) => {
      if (!(await tx.school.findUnique({ where: { id: schoolId } }))) throw new AppError(404, 'NOT_FOUND', 'School not found');
      const row = await tx.featureFlag.upsert({
        where: { school_id_feature: { school_id: schoolId, feature } },
        create: { school_id: schoolId, feature, enabled, updated_by: actorId },
        update: { enabled, updated_by: actorId, updated_at: new Date() },
      });
      return { school_id: schoolId, feature: row.feature, enabled: row.enabled };
    });
  }
}
