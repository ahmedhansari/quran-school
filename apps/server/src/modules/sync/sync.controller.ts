import { Body, Controller, Get, Headers, Post, Query, Req, UseGuards } from '@nestjs/common';
import { AuthService } from '../auth/auth.service.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { RequireFeature } from '../feature-flags/require-feature.decorator.js';
import { type PullQuery, SyncPullService } from './sync-pull.service.js';
import { SyncService } from './sync.service.js';

@Controller('sync')
@RequireFeature('daily_record_v1')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class SyncController {
  constructor(
    private readonly service: SyncService,
    private readonly pullService: SyncPullService,
    private readonly auth: AuthService,
  ) {}

  /** Each event is judged on its own: a rejected one never fails the rest of the batch. */
  @Post('push')
  @Roles('school_admin', 'teacher')
  async push(@SchoolId() schoolId: string, @Req() req: { user: AuthUser }, @Body() body: unknown, @Headers('x-device-id') header?: string) {
    await this.auth.assertDeviceActive(req.user.id, header, (body as { device_id?: string } | undefined)?.device_id);
    return this.service.push(schoolId, req.user, body);
  }

  /** What a device needs to work offline: its halaqat's roster and plans, plus events received after `since`. */
  @Get('pull')
  @Roles('school_admin', 'teacher')
  async pull(@SchoolId() schoolId: string, @Req() req: { user: AuthUser }, @Query() query: PullQuery, @Headers('x-device-id') header?: string) {
    await this.auth.assertDeviceActive(req.user.id, header, query.device_id);
    return this.pullService.pull(schoolId, req.user, query);
  }
}
