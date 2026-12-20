import { Body, Controller, Param, ParseUUIDPipe, Put, Req, UseGuards } from '@nestjs/common';
import { IsBoolean } from 'class-validator';
import { Audited } from '../../common/audit/audited.decorator.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { PlatformAdminGuard } from '../auth/platform-admin.guard.js';
import { FeatureFlagsService } from './feature-flags.service.js';

class SetFeatureDto {
  @IsBoolean() enabled!: boolean;
}

@Controller('schools')
export class FeatureFlagsController {
  constructor(private readonly service: FeatureFlagsService) {}

  @Put(':id/features/:feature')
  @UseGuards(PlatformAdminGuard)
  @Audited('school.feature_set')
  async set(
    @Param('id', ParseUUIDPipe) id: string,
    @Param('feature') feature: string,
    @Body() dto: SetFeatureDto,
    @Req() req: { user: AuthUser; schoolId?: string },
  ) {
    const result = await this.service.set(id, feature, dto.enabled, req.user.id);
    req.schoolId = id; // the audit row belongs to the school
    return result;
  }
}
