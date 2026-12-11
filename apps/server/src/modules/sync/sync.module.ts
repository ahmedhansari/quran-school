import { Module } from '@nestjs/common';
import { SyncController } from './sync.controller.js';
import { SyncPullService } from './sync-pull.service.js';
import { SyncService } from './sync.service.js';

@Module({ controllers: [SyncController], providers: [SyncService, SyncPullService] })
export class SyncModule {}
