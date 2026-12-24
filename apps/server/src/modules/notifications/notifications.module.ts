import { Module } from '@nestjs/common';
import { ExternalNotificationsModule } from '../external-notifications/external-notifications.module.js';
import { PilotModule } from '../pilot/pilot.module.js';
import { DashboardModule } from '../dashboard/dashboard.module.js';
import { ProgressModule } from '../progress/progress.module.js';
import { NotificationsService } from './notifications.service.js';
import { loadServiceAccount } from './fcm-account.js';
import { FCM_ACCOUNT, FCM_FETCH, PushSender } from './push-sender.js';
import { SchoolJobsService } from './school-jobs.service.js';

@Module({
  imports: [ProgressModule, DashboardModule, PilotModule, ExternalNotificationsModule],
  providers: [
    NotificationsService,
    PushSender,
    SchoolJobsService,
    { provide: FCM_ACCOUNT, useFactory: () => loadServiceAccount() },
    { provide: FCM_FETCH, useValue: globalThis.fetch },
  ],
  exports: [NotificationsService, SchoolJobsService],
})
export class NotificationsModule {}
