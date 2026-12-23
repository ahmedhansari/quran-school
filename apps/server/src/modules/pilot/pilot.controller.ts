import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { PlatformAdminGuard } from '../auth/platform-admin.guard.js';
import { PilotService } from './pilot.service.js';

@Controller('platform')
@UseGuards(PlatformAdminGuard)
export class PilotController {
  constructor(private readonly service: PilotService) {}

  @Get('pilot')
  report(@Query('date') date?: string) {
    return this.service.report(date);
  }
}
