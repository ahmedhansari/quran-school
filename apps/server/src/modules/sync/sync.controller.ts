import { Body, Controller, Post, Req, UseGuards } from '@nestjs/common';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { SyncService } from './sync.service.js';

@Controller('sync')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class SyncController {
  constructor(private readonly service: SyncService) {}

  /** Each event is judged on its own: a rejected one never fails the rest of the batch. */
  @Post('push')
  @Roles('school_admin', 'teacher')
  push(@SchoolId() schoolId: string, @Req() req: { user: AuthUser }, @Body() body: unknown) {
    return this.service.push(schoolId, req.user, body);
  }
}
