import { Body, Controller, Get, Param, ParseUUIDPipe, Patch, Post, Put, Req, UseGuards } from '@nestjs/common';
import { Audited } from '../../common/audit/audited.decorator.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { PlatformAdminGuard } from '../auth/platform-admin.guard.js';
import { CreateSchoolDto, SetMushafEditionDto, UpdateSchoolDto } from './dto.js';
import { SchoolsService } from './schools.service.js';

type Req = { user: AuthUser; schoolId?: string };

@Controller('schools')
export class SchoolsController {
  constructor(private readonly service: SchoolsService) {}

  @Post()
  @UseGuards(PlatformAdminGuard)
  @Audited('school.create')
  async create(@Body() dto: CreateSchoolDto, @Req() req: Req) {
    const created = await this.service.create(dto, req.user.id);
    req.schoolId = created.school.id; // the audit row belongs to the new school
    return created;
  }

  @Get(':id')
  get(@Param('id', ParseUUIDPipe) id: string, @Req() req: Req) {
    return this.service.get(id, req.user);
  }

  @Patch(':id')
  @Audited('school.update')
  async update(@Param('id', ParseUUIDPipe) id: string, @Body() dto: UpdateSchoolDto, @Req() req: Req) {
    const school = await this.service.update(id, dto, req.user);
    req.schoolId = id; // lets the audit row belong to the school
    return school;
  }

  /** Platform admin only, and only until the first recitation locks the school's riwayah. */
  @Put(':id/mushaf-edition')
  @UseGuards(PlatformAdminGuard)
  @Audited('school.mushaf_edition')
  async setEdition(@Param('id', ParseUUIDPipe) id: string, @Body() dto: SetMushafEditionDto, @Req() req: Req) {
    const school = await this.service.setMushafEdition(id, dto.mushaf_edition);
    req.schoolId = id;
    return school;
  }
}
