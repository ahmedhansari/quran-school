import { Module } from '@nestjs/common';
import { ProgressModule } from '../progress/progress.module.js';
import { NotificationsService } from './notifications.service.js';
import { PushSender } from './push-sender.js';
import { SchoolJobsService } from './school-jobs.service.js';

@Module({
  imports: [ProgressModule],
  providers: [NotificationsService, PushSender, SchoolJobsService],
  exports: [NotificationsService, SchoolJobsService],
})
export class NotificationsModule {}
