import { Body, Controller, Get, Post, Query, Req, UseGuards } from '@nestjs/common';
import { IsIn, IsISO8601, IsString, IsUUID, Matches } from 'class-validator';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { RequireFeature } from '../feature-flags/require-feature.decorator.js';
import { StaffAttendanceService } from './staff-attendance.service.js';

export class MarkDto {
  @Matches(/^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i) id!: string;
  @IsUUID() user_id!: string;
  @IsString() @Matches(/^\d{4}-\d{2}-\d{2}$/) session_date!: string;
  @IsIn(['present', 'absent', 'late', 'excused']) status!: 'present' | 'absent' | 'late' | 'excused';
  @IsISO8601({ strict: true }) recorded_at!: string;
}

type Req_ = { user: AuthUser };

@Controller('staff-attendance')
@RequireFeature('staff_attendance')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class StaffAttendanceController {
  constructor(private readonly service: StaffAttendanceService) {}

  /** FR-042a: the school admin takes the roll. */
  @Get()
  @Roles('school_admin')
  day(@SchoolId() schoolId: string, @Query('date') date?: string) {
    return this.service.day(schoolId, date);
  }

  @Post()
  @Roles('school_admin')
  @Audited('staff_attendance.record')
  mark(@SchoolId() schoolId: string, @Body() dto: MarkDto, @Req() req: Req_) {
    return this.service.mark(schoolId, req.user.id, dto);
  }

  /** FR-042b: everyone else sees only their own. */
  @Get('me')
  @Roles('school_admin', 'supervisor', 'teacher')
  mine(@SchoolId() schoolId: string, @Req() req: Req_, @Query('from') from?: string, @Query('to') to?: string) {
    return this.service.mine(schoolId, req.user, from, to);
  }
}
