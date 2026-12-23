import { Controller, Get, Param, ParseUUIDPipe, Query, Req, UseGuards } from '@nestjs/common';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { AttendanceService } from './attendance.service.js';

@Controller('halaqat')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class AttendanceController {
  constructor(private readonly service: AttendanceService) {}

  @Get(':halaqaId/attendance')
  @Roles('school_admin', 'teacher', 'supervisor')
  day(
    @SchoolId() schoolId: string,
    @Param('halaqaId', ParseUUIDPipe) halaqaId: string,
    @Req() req: { user: AuthUser },
    @Query('date') date?: string,
  ) {
    return this.service.day(schoolId, req.user, halaqaId, date);
  }
}
