import { Controller, Get, UseGuards } from '@nestjs/common';
import { PlatformAdminGuard } from '../auth/platform-admin.guard.js';
import { PlatformService } from './platform.service.js';

@Controller('platform')
@UseGuards(PlatformAdminGuard)
export class PlatformController {
  constructor(private readonly service: PlatformService) {}

  @Get('schools')
  schools() {
    return this.service.schools();
  }

  @Get('organizations')
  organizations() {
    return this.service.organizations();
  }
}
