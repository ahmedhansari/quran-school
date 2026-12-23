import { Body, Controller, Delete, Get, Param, ParseUUIDPipe, Post, Req, UseGuards } from '@nestjs/common';
import { IsString, Matches } from 'class-validator';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { RequireFeature } from '../feature-flags/require-feature.decorator.js';
import { TransfersService } from './transfers.service.js';

export class RedeemDto {
  @IsString() @Matches(/^[A-Za-z0-9]{10}$/) code!: string;
}
type Req_ = { user: AuthUser };

@Controller('transfers')
@RequireFeature('transfers')
@UseGuards(SchoolScopeGuard, RolesGuard)
@Roles('school_admin')
export class TransfersController {
  constructor(private readonly service: TransfersService) {}

  @Get()
  @Audited('transfer.read')
  list(@SchoolId() schoolId: string) {
    return this.service.list(schoolId);
  }

  /** The receiving school presents the code its guardian gave it. */
  @Post('redeem')
  @Audited('transfer.redeem')
  redeem(@SchoolId() schoolId: string, @Body() dto: RedeemDto) {
    return this.service.redeem(schoolId, dto.code);
  }

  /** The school the student leaves approves, and a summary is taken in its own scope. */
  @Post(':id/approve')
  @Audited('transfer.approve')
  approve(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.service.approve(schoolId, id);
  }

  @Post(':id/complete')
  @Audited('transfer.complete')
  complete(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.service.complete(schoolId, id);
  }

  @Get(':id/summary')
  @Audited('transfer.summary.read')
  summary(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.service.summary(schoolId, id);
  }
}

/** FR-014a: the guardian's consent is the start of every transfer. */
@Controller('guardian')
@RequireFeature('transfers')
@UseGuards(SchoolScopeGuard, RolesGuard)
@Roles('guardian')
export class GuardianTransfersController {
  constructor(private readonly service: TransfersService) {}

  @Post('children/:studentId/transfer-code')
  @Audited('transfer.offer')
  offer(@SchoolId() schoolId: string, @Param('studentId', ParseUUIDPipe) studentId: string, @Req() req: Req_) {
    return this.service.offer(schoolId, req.user, studentId);
  }

  @Delete('transfer-offers/:id')
  @Audited('transfer.withdraw')
  withdraw(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Req() req: Req_) {
    return this.service.withdraw(schoolId, req.user, id);
  }
}
