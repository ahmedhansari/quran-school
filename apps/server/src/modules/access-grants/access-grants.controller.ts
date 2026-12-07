import { Body, Controller, Delete, Get, Param, ParseUUIDPipe, Post, Req, UseGuards } from '@nestjs/common';
import { IsIn, IsOptional, IsUUID } from 'class-validator';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { AccessGrantsService } from './access-grants.service.js';

class CreateGrantDto {
  @IsUUID() user_id!: string;
  @IsIn(['school', 'section', 'halaqa']) scope_type!: 'school' | 'section' | 'halaqa';
  @IsOptional() @IsUUID() scope_id?: string;
}

@Controller('access-grants')
@UseGuards(SchoolScopeGuard, RolesGuard)
@Roles('school_admin')
export class AccessGrantsController {
  constructor(private readonly service: AccessGrantsService) {}

  @Get()
  list(@SchoolId() schoolId: string) {
    return this.service.list(schoolId);
  }

  @Post()
  @Audited('access_grant.create')
  create(@SchoolId() schoolId: string, @Body() dto: CreateGrantDto, @Req() req: { user: AuthUser }) {
    return this.service.create(schoolId, req.user.id, dto);
  }

  @Delete(':id')
  @Audited('access_grant.revoke')
  revoke(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.service.revoke(schoolId, id);
  }
}
