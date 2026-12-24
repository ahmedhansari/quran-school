import { Module } from '@nestjs/common';
import { OrgStatsController } from './org-stats.controller.js';
import { OrgStatsService } from './org-stats.service.js';

@Module({ controllers: [OrgStatsController], providers: [OrgStatsService], exports: [OrgStatsService] })
export class OrgStatsModule {}
