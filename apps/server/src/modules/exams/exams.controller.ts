import { Body, Controller, Delete, Get, Param, ParseUUIDPipe, Post, Put, Query, Req, UseGuards } from '@nestjs/common';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { RequireFeature } from '../feature-flags/require-feature.decorator.js';
import { AssignDto, ResultDto, SettingsDto } from './dto.js';
import { ExamsService } from './exams.service.js';

type Req_ = { user: AuthUser };

@Controller('exams')
@RequireFeature('exams')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class ExamsController {
  constructor(private readonly service: ExamsService) {}

  @Get('settings')
  @Roles('school_admin')
  settings(@SchoolId() schoolId: string) {
    return this.service.settings(schoolId);
  }

  @Put('settings')
  @Roles('school_admin')
  @Audited('exam.settings')
  setSettings(@SchoolId() schoolId: string, @Body() dto: SettingsDto) {
    return this.service.setSettings(schoolId, dto);
  }

  @Get('ready')
  @Roles('school_admin', 'supervisor')
  ready(@SchoolId() schoolId: string) {
    return this.service.ready(schoolId);
  }

  @Post('assignments')
  @Roles('school_admin')
  @Audited('exam.assign')
  assign(@SchoolId() schoolId: string, @Body() dto: AssignDto, @Req() req: Req_) {
    return this.service.assign(schoolId, req.user.id, dto);
  }

  @Get('assignments')
  @Roles('school_admin', 'teacher', 'supervisor')
  assignments(@SchoolId() schoolId: string, @Req() req: Req_) {
    return this.service.assignments(schoolId, req.user);
  }

  @Delete('assignments/:id')
  @Roles('school_admin')
  @Audited('exam.assignment.cancel')
  cancel(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.service.cancel(schoolId, id);
  }

  /** Idempotent on `id`, which the device generates, so the app can resend it safely after any failure. */
  @Post('results')
  @Roles('school_admin', 'teacher', 'supervisor')
  @Audited('exam.result.record')
  record(@SchoolId() schoolId: string, @Body() dto: ResultDto, @Req() req: Req_) {
    return this.service.record(schoolId, req.user, dto);
  }

  @Get('results')
  @Roles('school_admin', 'teacher', 'supervisor')
  @Audited('exam.result.read')
  results(@SchoolId() schoolId: string, @Req() req: Req_, @Query('student_id') studentId?: string) {
    return this.service.results(schoolId, req.user, studentId);
  }

  /** Teacher grade against committee score: for the school admin only (FR-061a). */
  @Get('gap')
  @Roles('school_admin')
  @Audited('exam.gap.read')
  gap(@SchoolId() schoolId: string) {
    return this.service.gap(schoolId);
  }
}

@Controller('guardian')
@RequireFeature('exams')
@UseGuards(SchoolScopeGuard, RolesGuard)
@Roles('guardian')
export class GuardianExamsController {
  constructor(private readonly service: ExamsService) {}

  @Get('children/:studentId/exams')
  exams(@SchoolId() schoolId: string, @Param('studentId', ParseUUIDPipe) studentId: string, @Req() req: Req_) {
    return this.service.forGuardian(schoolId, req.user, studentId);
  }
}
