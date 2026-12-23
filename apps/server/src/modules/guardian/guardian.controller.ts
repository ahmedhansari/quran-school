import { Body, Controller, Get, Param, ParseUUIDPipe, Post, Put, Req, UseGuards } from '@nestjs/common';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { RequireFeature } from '../feature-flags/require-feature.decorator.js';
import { PutPrefsDto } from './dto.js';
import { GuardianService } from './guardian.service.js';

type Req_ = { user: AuthUser };

@Controller('guardian')
@RequireFeature('guardian_portal')
@UseGuards(SchoolScopeGuard, RolesGuard)
@Roles('guardian')
export class GuardianController {
  constructor(private readonly service: GuardianService) {}

  @Get('children')
  children(@SchoolId() schoolId: string, @Req() req: Req_) {
    return this.service.children(schoolId, req.user);
  }

  @Get('children/:studentId/timeline')
  timeline(@SchoolId() schoolId: string, @Param('studentId', ParseUUIDPipe) studentId: string, @Req() req: Req_) {
    return this.service.timeline(schoolId, req.user, studentId);
  }

  @Get('children/:studentId/progress')
  progress(@SchoolId() schoolId: string, @Param('studentId', ParseUUIDPipe) studentId: string, @Req() req: Req_) {
    return this.service.progress(schoolId, req.user, studentId);
  }

  @Get('notification-prefs')
  prefs(@SchoolId() schoolId: string, @Req() req: Req_) {
    return this.service.prefs(schoolId, req.user);
  }

  @Put('notification-prefs')
  setPrefs(@SchoolId() schoolId: string, @Body() dto: PutPrefsDto, @Req() req: Req_) {
    return this.service.setPrefs(schoolId, req.user, dto.frequency);
  }

  @Get('notifications')
  notifications(@SchoolId() schoolId: string, @Req() req: Req_) {
    return this.service.notifications(schoolId, req.user);
  }

  @Post('notifications/:id/read')
  markRead(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Req() req: Req_) {
    return this.service.markRead(schoolId, req.user, id);
  }
}
