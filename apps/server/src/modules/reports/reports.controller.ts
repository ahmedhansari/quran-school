import { Controller, Get, Param, ParseUUIDPipe, Query, Req, UseGuards } from '@nestjs/common';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { RequireFeature } from '../feature-flags/require-feature.decorator.js';
import { ReportsService } from './reports.service.js';

type Req_ = { user: AuthUser };

/** FR-072a: the school admin and the supervisors granted access, within what they may see. */
@Controller('reports')
@RequireFeature('reports')
@UseGuards(SchoolScopeGuard, RolesGuard)
@Roles('school_admin', 'supervisor')
export class ReportsController {
  constructor(private readonly service: ReportsService) {}

  @Get('halaqa/:halaqaId')
  @Audited('report.halaqa.read')
  halaqa(@SchoolId() schoolId: string, @Param('halaqaId', ParseUUIDPipe) id: string, @Query('from') from: string, @Query('to') to: string, @Req() req: Req_) {
    return this.service.halaqa(schoolId, req.user, id, from, to);
  }

  @Get('teacher/:userId')
  @Audited('report.teacher.read')
  teacher(@SchoolId() schoolId: string, @Param('userId', ParseUUIDPipe) id: string, @Query('from') from: string, @Query('to') to: string, @Req() req: Req_) {
    return this.service.teacher(schoolId, req.user, id, from, to);
  }
}
