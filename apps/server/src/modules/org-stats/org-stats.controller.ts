import { Controller, Get, Param, ParseUUIDPipe, Query, Req } from '@nestjs/common';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { OrgStatsService } from './org-stats.service.js';

/** Like `GET /organizations/:id/summary`: a JWT only, and the service answers 404 to anyone outside the organisation. */
@Controller('organizations')
export class OrgStatsController {
  constructor(private readonly service: OrgStatsService) {}

  @Get(':id/stats')
  stats(@Param('id', ParseUUIDPipe) id: string, @Query('from') from: string, @Query('to') to: string, @Req() req: { user: AuthUser }) {
    return this.service.stats(id, req.user, from, to);
  }
}
