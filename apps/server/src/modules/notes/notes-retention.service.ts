import { Injectable, Logger, type OnModuleDestroy, type OnModuleInit } from '@nestjs/common';
import { Queue, Worker } from 'bullmq';
import { newRedis, queuePrefix } from '../../common/queue/redis.js';
import { NotesService } from './notes.service.js';

/** Daily at 03:30 server time, where the app asks for it (NOTES_RETENTION_SCHEDULE=on), like the storage cleanup. */
@Injectable()
export class NotesRetentionService implements OnModuleInit, OnModuleDestroy {
  private readonly log = new Logger(NotesRetentionService.name);
  private queue?: Queue;
  private worker?: Worker;

  constructor(private readonly notes: NotesService) {}

  async onModuleInit() {
    if (process.env.NOTES_RETENTION_SCHEDULE !== 'on') return;
    const prefix = queuePrefix();
    this.queue = new Queue('notes-retention', { connection: newRedis(), prefix });
    this.queue.on('error', (e) => this.log.error(`queue: ${e.message}`));
    this.worker = new Worker('notes-retention', async () => this.notes.purgeAudio(), { connection: newRedis(), prefix });
    this.worker.on('error', (e) => this.log.error(`worker: ${e.message}`));
    await this.queue.upsertJobScheduler('daily', { pattern: '30 3 * * *' }, { name: 'purge' });
  }
  async onModuleDestroy() {
    await this.worker?.close();
    await this.queue?.close();
  }
}
