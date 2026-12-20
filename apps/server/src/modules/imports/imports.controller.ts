import { Controller, Get, Header, Param, ParseUUIDPipe, Post, Req, StreamableFile, UploadedFile, UseGuards, UseInterceptors } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { type AuthUser, SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { ImportsService, MAX_FILE_BYTES } from './imports.service.js';

@Controller('imports')
@UseGuards(SchoolScopeGuard, RolesGuard)
@Roles('school_admin')
export class ImportsController {
  constructor(private readonly service: ImportsService) {}

  /** The school's own template: its halaqat are the dropdown. Declared before `:id` so "template" is not an id. */
  @Get('template')
  @Header('Content-Type', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')
  @Header('Content-Disposition', 'attachment; filename="import-template.xlsx"')
  async template(@SchoolId() schoolId: string) {
    return new StreamableFile(await this.service.template(schoolId));
  }

  @Post()
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: MAX_FILE_BYTES, files: 1 } }))
  @Audited('import.upload')
  upload(@SchoolId() schoolId: string, @UploadedFile() file: { buffer: Buffer } | undefined, @Req() req: { user: AuthUser }) {
    return this.service.upload(schoolId, req.user.id, file);
  }

  @Post(':id/commit')
  @Audited('import.commit')
  commit(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string, @Req() req: { user: AuthUser }) {
    return this.service.commit(schoolId, req.user.id, id);
  }

  @Get(':id')
  get(@SchoolId() schoolId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.service.get(schoolId, id);
  }
}
