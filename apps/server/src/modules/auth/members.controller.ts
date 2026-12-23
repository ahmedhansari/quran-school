import { Controller, Get, Param, ParseUUIDPipe, Post, Req, UseGuards } from '@nestjs/common';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from './roles.decorator.js';
import { RolesGuard } from './roles.guard.js';
import { DevicesService } from './devices.service.js';
import { SetupCodesService } from './setup-codes.service.js';

@Controller('members')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class MembersController {
  constructor(
    private readonly setupCodes: SetupCodesService,
    private readonly devices: DevicesService,
  ) {}

  @Get(':userId/devices')
  @Roles('school_admin')
  list(@SchoolId() schoolId: string, @Param('userId', ParseUUIDPipe) userId: string) {
    return this.devices.list(schoolId, userId);
  }

  @Post(':userId/devices/:deviceId/revoke')
  @Roles('school_admin')
  @Audited('device.revoke')
  revoke(
    @SchoolId() schoolId: string,
    @Param('userId', ParseUUIDPipe) userId: string,
    @Param('deviceId') deviceId: string,
    @Req() req: { user: { id: string } },
  ) {
    return this.devices.revoke(schoolId, req.user.id, userId, deviceId);
  }

  @Post(':userId/setup-code')
  @Roles('school_admin')
  @Audited('member.password_reset')
  issue(@SchoolId() schoolId: string, @Param('userId', ParseUUIDPipe) userId: string, @Req() req: { user: { id: string } }) {
    return this.setupCodes.issue(schoolId, req.user.id, userId);
  }
}
