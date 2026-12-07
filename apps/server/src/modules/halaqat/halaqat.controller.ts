import { Body, Controller, Get, Param, ParseUUIDPipe, Patch, Post, Req, UseGuards } from '@nestjs/common';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { AddTeacherDto, CreateHalaqaDto, CreateSectionDto, EnrollDto, UpdateHalaqaDto } from './dto.js';
import { HalaqatService } from './halaqat.service.js';

type R = { user: AuthUser };

@Controller('sections')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class SectionsController {
  constructor(private readonly service: HalaqatService) {}

  @Get()
  @Roles('school_admin')
  list(@SchoolId() schoolId: string) {
    return this.service.listSections(schoolId);
  }

  @Post()
  @Roles('school_admin')
  @Audited('section.create')
  create(@SchoolId() schoolId: string, @Body() dto: CreateSectionDto) {
    return this.service.createSection(schoolId, dto);
  }
}

@Controller('halaqat')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class HalaqatController {
  constructor(private readonly service: HalaqatService) {}

  @Get()
  @Roles('school_admin', 'teacher', 'supervisor')
  list(@SchoolId() schoolId: string, @Req() req: R) {
    return this.service.list(schoolId, req.user);
  }

  @Post()
  @Roles('school_admin')
  @Audited('halaqa.create')
  create(@SchoolId() schoolId: string, @Body() dto: CreateHalaqaDto) {
    return this.service.create(schoolId, dto);
  }

  @Patch(':id')
  @Roles('school_admin')
  @Audited('halaqa.update')
  update(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Body() dto: UpdateHalaqaDto) {
    return this.service.update(schoolId, id, dto);
  }

  @Post(':id/teachers')
  @Roles('school_admin')
  @Audited('halaqa.teacher_add')
  addTeacher(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Body() dto: AddTeacherDto) {
    return this.service.addTeacher(schoolId, id, dto);
  }

  @Post(':id/enrollments')
  @Roles('school_admin', 'teacher')
  @Audited('enrollment.create')
  enroll(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Body() dto: EnrollDto, @Req() req: R) {
    return this.service.enroll(schoolId, req.user, id, dto.student_id);
  }
}

@Controller('enrollments')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class EnrollmentsController {
  constructor(private readonly service: HalaqatService) {}

  @Post(':id/end')
  @Roles('school_admin', 'teacher')
  @Audited('enrollment.end')
  end(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Req() req: R) {
    return this.service.endEnrollment(schoolId, req.user, id);
  }
}
