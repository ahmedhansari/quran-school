import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { NotificationsModule } from '../notifications/notifications.module.js';
import { ProgressModule } from '../progress/progress.module.js';
import { SyncController } from './sync.controller.js';
import { SyncPullService } from './sync-pull.service.js';
import { SyncService } from './sync.service.js';

@Module({ imports: [AuthModule, ProgressModule, NotificationsModule], controllers: [SyncController], providers: [SyncService, SyncPullService] })
export class SyncModule {}
