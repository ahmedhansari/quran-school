import { Controller, Delete, Get, Header, Put, Res, StreamableFile, UploadedFile, UseGuards, UseInterceptors } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { Audited } from '../../common/audit/audited.decorator.js';
import { SchoolId } from '../../common/school-scope/school-id.decorator.js';
import { SchoolScopeGuard } from '../../common/school-scope/school-scope.guard.js';
import { Roles } from '../auth/roles.decorator.js';
import { RolesGuard } from '../auth/roles.guard.js';
import { MAX_LOGO_BYTES, SchoolLogoService } from './school-logo.service.js';

/** The optional school logo, printed on certificates and reports. Any member may read it; only the school admin changes it. */
@Controller('school-logo')
@UseGuards(SchoolScopeGuard, RolesGuard)
export class SchoolLogoController {
  constructor(private readonly service: SchoolLogoService) {}

  @Get()
  @Header('Cache-Control', 'private, no-cache')
  async get(@SchoolId() schoolId: string, @Res({ passthrough: true }) res: { setHeader(k: string, v: string): void }) {
    const logo = await this.service.get(schoolId);
    res.setHeader('Content-Type', logo.type);
    res.setHeader('X-Content-Type-Options', 'nosniff');
    return new StreamableFile(logo.data);
  }

  @Put()
  @Roles('school_admin')
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: MAX_LOGO_BYTES, files: 1 } }))
  @Audited('school.logo_set')
  async set(@SchoolId() schoolId: string, @UploadedFile() file: { buffer: Buffer } | undefined) {
    await this.service.set(schoolId, file);
    return { has_logo: true };
  }

  @Delete()
  @Roles('school_admin')
  @Audited('school.logo_remove')
  async remove(@SchoolId() schoolId: string) {
    await this.service.remove(schoolId);
    return { has_logo: false };
  }
}
