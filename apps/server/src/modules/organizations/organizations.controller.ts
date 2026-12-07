import { Body, Controller, Get, Param, ParseUUIDPipe, Post, Req, UseGuards } from '@nestjs/common';
import { IsString, MaxLength, MinLength } from 'class-validator';
import { Audited } from '../../common/audit/audited.decorator.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { PlatformAdminGuard } from '../auth/platform-admin.guard.js';
import { OrganizationsService } from './organizations.service.js';

class CreateOrganizationDto {
  @IsString() @MinLength(2) @MaxLength(120) name!: string;
}

@Controller('organizations')
export class OrganizationsController {
  constructor(private readonly service: OrganizationsService) {}

  @Post()
  @UseGuards(PlatformAdminGuard)
  @Audited('organization.create')
  create(@Body() dto: CreateOrganizationDto) {
    return this.service.create(dto.name);
  }

  /** Aggregate counts only: no names of students, teachers or guardians. */
  @Get(':id/summary')
  summary(@Param('id', ParseUUIDPipe) id: string, @Req() req: { user: AuthUser }) {
    return this.service.summary(id, req.user);
  }
}
