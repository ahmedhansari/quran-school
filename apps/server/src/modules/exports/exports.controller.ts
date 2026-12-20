import { Controller, Get, Param, ParseUUIDPipe, Post, Query, Req, StreamableFile, UseGuards, Header } from '@nestjs/common';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Public } from '../auth/public.decorator.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { ExportsService } from './exports.service.js';

@Controller('exports')
export class ExportsController {
  constructor(private readonly service: ExportsService) {}

  @Post()
  @UseGuards(SchoolScopeGuard, RolesGuard)
  @Roles('school_admin')
  @Audited('export.request')
  request(@SchoolId() schoolId: string, @Req() req: { user: AuthUser }) {
    return this.service.request(schoolId, req.user.id);
  }

  @Get(':id')
  @UseGuards(SchoolScopeGuard, RolesGuard)
  @Roles('school_admin')
  status(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Req() req: { originalUrl: string }) {
    return this.service.status(schoolId, id, req.originalUrl.split('?')[0]!);
  }

  /** Reached through the signed link in `download_url`; needs no sign-in. */
  @Public()
  @Get(':id/download')
  @Header('Content-Type', 'application/zip')
  @Header('Content-Disposition', 'attachment; filename="school-export.zip"')
  @Header('Cache-Control', 'no-store')
  async download(@Param('id', ParseUUIDPipe) id: string, @Query('s') s?: string, @Query('exp') exp?: string, @Query('sig') sig?: string) {
    return new StreamableFile(await this.service.download(id, s, exp, sig));
  }
}
