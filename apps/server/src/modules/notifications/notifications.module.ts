import { Module } from '@nestjs/common';
import { PilotModule } from '../pilot/pilot.module.js';
import { DashboardModule } from '../dashboard/dashboard.module.js';
import { ProgressModule } from '../progress/progress.module.js';
import { NotificationsService } from './notifications.service.js';
import { PushSender } from './push-sender.js';
import { SchoolJobsService } from './school-jobs.service.js';

@Module({
  imports: [ProgressModule, DashboardModule, PilotModule],
  providers: [NotificationsService, PushSender, SchoolJobsService],
  exports: [NotificationsService, SchoolJobsService],
})
export class NotificationsModule {}
