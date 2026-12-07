import { Body, Controller, Post, UseGuards } from '@nestjs/common';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { CreateLinkCodeDto } from './dto.js';
import { LinkCodesService } from './link-codes.service.js';
import { Roles } from './roles.decorator.js';
import { RolesGuard } from './roles.guard.js';

@Controller('link-codes')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class LinkCodesController {
  constructor(private readonly service: LinkCodesService) {}

  @Post()
  @Roles('school_admin')
  @Audited('link_code.create')
  create(@SchoolId() schoolId: string, @Body() dto: CreateLinkCodeDto) {
    return this.service.create(schoolId, dto);
  }
}
