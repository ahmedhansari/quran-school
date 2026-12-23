import { Body, Controller, Get, Param, ParseUUIDPipe, Patch, Post, Put, Query, Req, UseGuards } from '@nestjs/common';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { CreateStaffDto, CreateStudentDto, LinkGuardianDto, ListStudentsQuery, PhotoConsentDto, UpdateStudentDto } from './dto.js';
import { PeopleService } from './people.service.js';

@Controller('students')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class PeopleController {
  constructor(private readonly service: PeopleService) {}

  @Get()
  @Roles('school_admin', 'teacher', 'supervisor')
  @Audited('student.read')
  list(@SchoolId() schoolId: string, @Query() query: ListStudentsQuery, @Req() req: { user: AuthUser }) {
    return this.service.list(schoolId, req.user, query);
  }

  @Post()
  @Roles('school_admin')
  @Audited('student.create')
  create(@SchoolId() schoolId: string, @Body() dto: CreateStudentDto) {
    return this.service.create(schoolId, dto);
  }

  @Patch(':id')
  @Roles('school_admin')
  @Audited('student.update')
  update(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Body() dto: UpdateStudentDto) {
    return this.service.update(schoolId, id, dto);
  }

  @Post(':id/guardians')
  @Roles('school_admin')
  @Audited('student.guardian_link')
  linkGuardian(
    @SchoolId() schoolId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: LinkGuardianDto,
    @Req() req: { user: AuthUser },
  ) {
    return this.service.linkGuardian(schoolId, req.user.id, id, dto);
  }

  @Put(':id/photo-consent')
  @Roles('guardian')
  @Audited('student.photo_consent')
  photoConsent(
    @SchoolId() schoolId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: PhotoConsentDto,
    @Req() req: { user: AuthUser },
  ) {
    return this.service.setPhotoConsent(schoolId, req.user.id, id, dto.consent);
  }
}

@Controller('staff')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class StaffController {
  constructor(private readonly service: PeopleService) {}

  @Get()
  @Roles('school_admin')
  @Audited('staff.read')
  list(@SchoolId() schoolId: string) {
    return this.service.listStaff(schoolId);
  }

  @Post()
  @Roles('school_admin')
  @Audited('staff.create')
  create(@SchoolId() schoolId: string, @Body() dto: CreateStaffDto, @Req() req: { user: AuthUser }) {
    return this.service.createStaff(schoolId, req.user.id, dto);
  }
}
