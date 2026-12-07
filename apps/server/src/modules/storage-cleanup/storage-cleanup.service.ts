import { Inject, Injectable, Logger, type OnModuleDestroy, type OnModuleInit } from '@nestjs/common';
import { Queue, Worker } from 'bullmq';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { newRedis, queuePrefix } from '../../common/queue/redis.js';
import { FILE_STORE, type FileStore } from '../../common/storage/file-store.js';

const IMPORT_RETENTION_DAYS = 7;
const QUEUE = 'storage-cleanup';

type Candidate = { kind: 'export' | 'import'; id: string; file_key: string };

/** Removes files that are past their retention: expired export ZIPs and uploaded import workbooks older than 7 days. */
@Injectable()
export class StorageCleanupService implements OnModuleInit, OnModuleDestroy {
  private readonly log = new Logger(StorageCleanupService.name);
  private queue?: Queue;
  private worker?: Worker;

  constructor(
    private readonly prisma: PrismaService,
    @Inject(FILE_STORE) private readonly files: FileStore,
  ) {}

  /** Daily at 03:00 server time, but only where the app asks for it (STORAGE_CLEANUP_SCHEDULE=on), so tests and scripts stay quiet. */
  async onModuleInit() {
    if (process.env.STORAGE_CLEANUP_SCHEDULE !== 'on') return;
    const prefix = queuePrefix();
    this.queue = new Queue(QUEUE, { connection: newRedis(), prefix });
    this.queue.on('error', (e) => this.log.error(`queue: ${e.message}`));
    this.worker = new Worker(QUEUE, () => this.run().then(() => undefined), { connection: newRedis(), prefix });
    this.worker.on('error', (e) => this.log.error(`worker: ${e.message}`));
    await this.queue.upsertJobScheduler('daily', { pattern: '0 3 * * *' }, { name: 'cleanup' });
  }
  async onModuleDestroy() {
    await this.worker?.close();
    await this.queue?.close();
  }

  async run(now = new Date()) {
    const candidates = await this.prisma.client.$queryRaw<Candidate[]>`
      SELECT kind, id, file_key FROM storage_cleanup_candidates(${now}::timestamptz, ${`${IMPORT_RETENTION_DAYS} days`}::interval)`;
    const done: Record<'export' | 'import', string[]> = { export: [], import: [] };
    for (const c of candidates) {
      try {
        await this.files.delete(c.file_key);
        done[c.kind].push(c.id);
      } catch (e) {
        // Leave the row as it is: the next run retries it.
        this.log.error(`could not delete ${c.kind} file ${c.id}: ${(e as Error).message}`);
      }
    }
    for (const kind of ['export', 'import'] as const) {
      if (done[kind].length) await this.prisma.client.$queryRaw`SELECT storage_mark_cleaned(${kind}, ${done[kind]}::uuid[])`;
    }
    return { exports: done.export.length, imports: done.import.length };
  }
}
