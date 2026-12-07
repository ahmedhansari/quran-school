import { Inject, Injectable, Logger, type OnModuleDestroy, type OnModuleInit } from '@nestjs/common';
import { Queue, Worker } from 'bullmq';
import { createHmac, timingSafeEqual } from 'node:crypto';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { newRedis, queuePrefix } from '../../common/queue/redis.js';
import { FILE_STORE, type FileStore } from '../../common/storage/file-store.js';
import { jwtSecret } from '../auth/auth.module.js';
import { EXPORT_TABLES, buildZip } from './export-format.js';

const TTL_MS = 24 * 3_600_000;
const QUEUE = 'exports';
const signingSecret = () => process.env.EXPORT_SIGNING_SECRET ?? jwtSecret();
const sign = (id: string, schoolId: string, exp: number) =>
  createHmac('sha256', signingSecret()).update(`export:${id}:${schoolId}:${exp}`).digest('hex');

type JobData = { exportId: string; schoolId: string };

@Injectable()
export class ExportsService implements OnModuleInit, OnModuleDestroy {
  private readonly log = new Logger(ExportsService.name);
  private queue!: Queue<JobData>;
  private worker!: Worker<JobData>;

  constructor(
    private readonly prisma: PrismaService,
    @Inject(FILE_STORE) private readonly files: FileStore,
  ) {}

  onModuleInit() {
    const prefix = queuePrefix();
    this.queue = new Queue<JobData>(QUEUE, { connection: newRedis(), prefix });
    this.queue.on('error', (e) => this.log.error(`queue: ${e.message}`));
    this.worker = new Worker<JobData>(QUEUE, (job) => this.build(job.data), { connection: newRedis(), prefix, concurrency: 2 });
    this.worker.on('error', (e) => this.log.error(`worker: ${e.message}`));
    this.worker.on('failed', (job, e) => {
      this.log.error(`export ${job?.data.exportId} failed: ${e.message}`);
      if (job && job.attemptsMade >= (job.opts.attempts ?? 1)) void this.setStatus(job.data, 'failed');
    });
  }
  async onModuleDestroy() {
    await this.worker?.close();
    await this.queue?.close();
  }

  async request(schoolId: string, userId: string) {
    const created = await this.prisma.withSchool(schoolId, async (tx) => {
      // One request at a time per school, even when two arrive together.
      await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtext(${'export:' + schoolId}))`;
      if (await tx.export.findFirst({ where: { status: { in: ['queued', 'running'] } } })) {
        throw new AppError(409, 'EXPORT_IN_PROGRESS', 'An export is already being prepared');
      }
      return tx.export.create({ data: { school_id: schoolId, requested_by: userId } });
    });
    await this.queue.add('build', { exportId: created.id, schoolId }, { attempts: 3, backoff: { type: 'exponential', delay: 2000 }, removeOnComplete: true });
    return { id: created.id, status: created.status };
  }

  async status(schoolId: string, id: string, basePath: string) {
    const e = await this.prisma.withSchool(schoolId, (tx) => tx.export.findUnique({ where: { id } }));
    if (!e) throw new AppError(404, 'NOT_FOUND', 'Export not found');
    if (e.status === 'done' && e.expires_at && e.expires_at < new Date()) throw expired();
    const out: { id: string; status: string; expires_at: Date | null; download_url?: string } = { id: e.id, status: e.status, expires_at: e.expires_at };
    if (e.status === 'done' && e.expires_at) {
      const exp = e.expires_at.getTime();
      out.download_url = `${basePath}/download?s=${schoolId}&exp=${exp}&sig=${sign(id, schoolId, exp)}`;
    }
    return out;
  }

  /** Public, signed link: no token, so the signature is the only credential. Any mismatch is a plain 404. */
  async download(id: string, schoolId: string | undefined, expRaw: string | undefined, sig: string | undefined) {
    const notFound = () => new AppError(404, 'NOT_FOUND', 'Export not found');
    const exp = Number(expRaw);
    if (!schoolId || !sig || !Number.isFinite(exp) || !/^[0-9a-f-]{36}$/i.test(schoolId)) throw notFound();
    const want = Buffer.from(sign(id, schoolId, exp));
    const got = Buffer.from(sig);
    if (want.length !== got.length || !timingSafeEqual(want, got)) throw notFound();
    if (exp < Date.now()) throw expired();
    const e = await this.prisma.withSchool(schoolId, (tx) => tx.export.findUnique({ where: { id } }));
    if (!e || e.status !== 'done' || !e.file_key || !e.expires_at) throw notFound();
    if (e.expires_at < new Date()) throw expired();
    const data = await this.files.get(e.file_key);
    if (!data) throw notFound();
    return data;
  }

  private async setStatus(d: JobData, status: 'running' | 'failed') {
    await this.prisma.withSchool(d.schoolId, (tx) => tx.export.updateMany({ where: { id: d.exportId }, data: { status } }));
  }

  private async build(d: JobData) {
    await this.setStatus(d, 'running');
    const data = await this.prisma.withSchool(d.schoolId, async (tx) => {
      const out: Record<string, Record<string, unknown>[]> = {};
      for (const t of EXPORT_TABLES) out[t.name] = await tx.$queryRawUnsafe<Record<string, unknown>[]>(t.sql);
      return out;
    });
    const zip = buildZip(d.schoolId, data, new Date());
    const key = `exports/${d.schoolId}/${d.exportId}.zip`;
    await this.files.put(key, zip);
    await this.prisma.withSchool(d.schoolId, (tx) =>
      tx.export.updateMany({ where: { id: d.exportId }, data: { status: 'done', file_key: key, expires_at: new Date(Date.now() + TTL_MS) } }),
    );
  }
}

const expired = () => new AppError(410, 'EXPORT_EXPIRED', 'This export has expired. Request a new one.');
