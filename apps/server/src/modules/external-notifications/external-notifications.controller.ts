import { Body, Controller, Get, Param, Put, Req, UseGuards } from '@nestjs/common';
import { IsBoolean } from 'class-validator';
import { Audited } from '../../common/audit/audited.decorator.js';
import { AppError } from '../../common/errors/app-error.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { PlatformAdminGuard } from '../auth/platform-admin.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { RequireFeature } from '../feature-flags/require-feature.decorator.js';
import { type Channel, CHANNELS } from './message-provider.js';
import { ExternalNotificationsService } from './external-notifications.service.js';

class ConsentDto {
  @IsBoolean() granted!: boolean;
}
type Req_ = { user: AuthUser };

/** FR-053a: a guardian agrees, per channel, and may withdraw at any time. */
@Controller('guardian/channel-consents')
@RequireFeature('external_notifications')
@UseGuards(SchoolScopeGuard, RolesGuard)
@Roles('guardian')
export class ChannelConsentsController {
  constructor(private readonly service: ExternalNotificationsService) {}

  @Get()
  list(@SchoolId() schoolId: string, @Req() req: Req_) {
    return this.service.consents(schoolId, req.user.id);
  }

  @Put(':channel')
  @Audited('channel_consent.set')
  set(@SchoolId() schoolId: string, @Param('channel') channel: string, @Body() dto: ConsentDto, @Req() req: Req_) {
    if (!CHANNELS.includes(channel as Channel)) throw new AppError(422, 'VALIDATION_FAILED', 'Unknown channel', [{ field: 'channel', issue: 'unsupported' }]);
    return this.service.setConsent(schoolId, req.user.id, channel, dto.granted);
  }
}

@Controller('external-notifications')
@RequireFeature('external_notifications')
@UseGuards(SchoolScopeGuard, RolesGuard)
@Roles('school_admin')
export class ExternalNotificationsController {
  constructor(private readonly service: ExternalNotificationsService) {}

  @Get('status')
  status(@SchoolId() schoolId: string) {
    return this.service.status(schoolId);
  }
}

/** FR-053c: the platform admin sees every school's use against its monthly cap. */
@Controller('platform')
@UseGuards(PlatformAdminGuard)
export class ExternalUsageController {
  constructor(private readonly service: ExternalNotificationsService) {}

  @Get('external-usage')
  usage() {
    return this.service.usage();
  }
}
