import { Module } from '@nestjs/common';
import { StorageCleanupService } from './storage-cleanup.service.js';

@Module({ providers: [StorageCleanupService], exports: [StorageCleanupService] })
export class StorageCleanupModule {}
