import { Body, Controller, Delete, Get, Param, ParseUUIDPipe, Put, Req, UseGuards } from '@nestjs/common';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { PutPlanDto } from './dto.js';
import { PlansService } from './plans.service.js';

@Controller('students')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class PlansController {
  constructor(private readonly service: PlansService) {}

  @Get(':studentId/plan')
  @Roles('school_admin', 'teacher', 'supervisor')
  get(@SchoolId() schoolId: string, @Param('studentId', ParseUUIDPipe) studentId: string, @Req() req: { user: AuthUser }) {
    return this.service.get(schoolId, req.user, studentId);
  }

  @Delete(':studentId/plan')
  @Roles('school_admin', 'teacher')
  @Audited('plan.delete')
  remove(@SchoolId() schoolId: string, @Param('studentId', ParseUUIDPipe) studentId: string, @Req() req: { user: AuthUser }) {
    return this.service.remove(schoolId, req.user, studentId);
  }

  @Put(':studentId/plan')
  @Roles('school_admin', 'teacher')
  @Audited('plan.update')
  put(
    @SchoolId() schoolId: string,
    @Param('studentId', ParseUUIDPipe) studentId: string,
    @Body() dto: PutPlanDto,
    @Req() req: { user: AuthUser },
  ) {
    return this.service.put(schoolId, req.user, studentId, dto);
  }
}
