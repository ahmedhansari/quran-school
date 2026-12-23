import { Body, Controller, Get, Param, ParseUUIDPipe, Post, Query, UseGuards } from '@nestjs/common';
import { IsDateString, IsIn, IsOptional, IsString, IsUUID, Matches, MaxLength, MinLength } from 'class-validator';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { RequireFeature } from '../feature-flags/require-feature.decorator.js';
import { WaitingListService } from './waiting-list.service.js';

export class CreateRequestDto {
  @IsString() @MinLength(2) @MaxLength(160) student_name!: string;
  @IsString() @MinLength(2) @MaxLength(160) guardian_name!: string;
  @Matches(/^\+\d{8,15}$/) guardian_phone!: string;
  @IsIn(['m', 'f']) gender!: 'm' | 'f';
  @IsOptional() @IsDateString() birth_date?: string;
  @IsOptional() @IsString() @MaxLength(500) notes?: string;
}
export class AcceptDto {
  @IsOptional() @IsUUID() halaqa_id?: string;
}
export class DecisionDto {
  @IsOptional() @IsString() @MaxLength(500) reason?: string;
}

/** FR-015a: the school admin enters and decides requests. There is no public form in this release. */
@Controller('waiting-list')
@RequireFeature('waiting_list')
@UseGuards(SchoolScopeGuard, RolesGuard)
@Roles('school_admin')
export class WaitingListController {
  constructor(private readonly service: WaitingListService) {}

  @Post()
  @Audited('waiting.create')
  create(@SchoolId() schoolId: string, @Body() dto: CreateRequestDto) {
    return this.service.create(schoolId, dto);
  }

  @Get()
  @Audited('waiting.read')
  list(@SchoolId() schoolId: string, @Query('status') status?: string) {
    return this.service.list(schoolId, status);
  }

  @Post(':id/accept')
  @Audited('waiting.accept')
  accept(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Body() dto: AcceptDto) {
    return this.service.accept(schoolId, id, dto);
  }

  @Post(':id/reject')
  @Audited('waiting.reject')
  reject(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Body() dto: DecisionDto) {
    return this.service.close(schoolId, id, 'rejected', dto.reason);
  }

  @Post(':id/withdraw')
  @Audited('waiting.withdraw')
  withdraw(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Body() dto: DecisionDto) {
    return this.service.close(schoolId, id, 'withdrawn', dto.reason);
  }
}
