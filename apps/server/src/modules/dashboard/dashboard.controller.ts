import { Controller, Get, Param, ParseUUIDPipe, Query, Req, UseGuards } from '@nestjs/common';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { DashboardService } from './dashboard.service.js';
import { DashboardQuery } from './dto.js';

@Controller('students')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class StudentReportController {
  constructor(private readonly service: DashboardService) {}

  @Get(':studentId/report')
  @Roles('school_admin', 'supervisor', 'teacher')
  report(@SchoolId() schoolId: string, @Param('studentId', ParseUUIDPipe) studentId: string, @Req() req: { user: AuthUser }) {
    return this.service.report(schoolId, req.user, studentId);
  }
}

@Controller('schools')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class DashboardController {
  constructor(private readonly service: DashboardService) {}

  @Get(':id/dashboard')
  @Roles('school_admin', 'supervisor')
  get(
    @SchoolId() schoolId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Query() query: DashboardQuery,
    @Req() req: { user: AuthUser },
  ) {
    return this.service.get(schoolId, req.user, id, query.range ?? '7d', query.halaqa_id);
  }
}
