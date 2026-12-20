import { Inject, Injectable, Logger, type OnModuleDestroy, type OnModuleInit } from '@nestjs/common';
import { Queue, Worker } from 'bullmq';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { newRedis, queuePrefix } from '../../common/queue/redis.js';
import { FILE_STORE, type FileStore } from '../../common/storage/file-store.js';
import { MAX_ERRORS_SHOWN } from './columns.js';
import { commitRows } from './commit.js';
import { type HalaqaInfo, type StudentRow, type TeacherRow, parseWorkbook } from './parser.js';
import { buildTemplate } from './template.js';

type JobData = { importId: string; schoolId: string };
export const MAX_FILE_BYTES = 5 * 1024 * 1024;

type Preview = {
  fatal?: string;
  detail?: string;
  errors?: unknown[];
  valid_count?: number;
  teacher_valid_count?: number;
  guardian_count?: number;
  valid?: { students: unknown[]; teachers: unknown[] };
};

@Injectable()
export class ImportsService implements OnModuleInit, OnModuleDestroy {
  private readonly log = new Logger(ImportsService.name);
  private queue!: Queue<JobData>;
  private worker!: Worker<JobData>;

  constructor(
    private readonly prisma: PrismaService,
    @Inject(FILE_STORE) private readonly files: FileStore,
  ) {}

  onModuleInit() {
    const prefix = queuePrefix();
    this.queue = new Queue<JobData>('imports', { connection: newRedis(), prefix });
    this.queue.on('error', (e) => this.log.error(`queue: ${e.message}`));
    this.worker = new Worker<JobData>('imports', (job) => this.parse(job.data), { connection: newRedis(), prefix, concurrency: 2 });
    this.worker.on('error', (e) => this.log.error(`worker: ${e.message}`));
    this.worker.on('failed', (job, e) => {
      this.log.error(`import ${job?.data.importId} failed: ${e.message}`);
      if (job && job.attemptsMade >= (job.opts.attempts ?? 1)) void this.fail(job.data, 'PARSE_ERROR');
    });
  }
  async onModuleDestroy() {
    await this.worker?.close();
    await this.queue?.close();
  }

  async template(schoolId: string) {
    const names = await this.prisma.withSchool(schoolId, async (tx) =>
      (await tx.halaqa.findMany({ where: { status: 'active' }, orderBy: { name: 'asc' }, select: { name: true } })).map((h) => h.name),
    );
    return buildTemplate(names);
  }

  async upload(schoolId: string, userId: string, file: { buffer: Buffer } | undefined) {
    if (!file?.buffer?.length) throw new AppError(422, 'VALIDATION_FAILED', 'A file is required', [{ field: 'file', issue: 'required' }]);
    const created = await this.prisma.withSchool(schoolId, (tx) =>
      tx.import.create({ data: { school_id: schoolId, uploaded_by: userId, file_key: 'pending' } }),
    );
    const key = `imports/${schoolId}/${created.id}.xlsx`;
    await this.files.put(key, file.buffer);
    await this.prisma.withSchool(schoolId, (tx) => tx.import.update({ where: { id: created.id }, data: { file_key: key } }));
    await this.queue.add('parse', { importId: created.id, schoolId }, { attempts: 2, removeOnComplete: true });
    return { id: created.id, status: created.status };
  }

  async get(schoolId: string, id: string) {
    const i = await this.prisma.withSchool(schoolId, (tx) => tx.import.findUnique({ where: { id } }));
    if (!i) throw new AppError(404, 'NOT_FOUND', 'Import not found');
    const p = (i.preview ?? {}) as Preview;
    return {
      id: i.id,
      status: i.status,
      row_count: i.row_count,
      error_count: i.error_count,
      valid_count: p.valid_count ?? 0,
      teacher_valid_count: p.teacher_valid_count ?? 0,
      guardian_count: p.guardian_count ?? 0,
      errors: p.errors ?? [],
      ...(p.fatal ? { fatal: p.fatal, detail: p.detail ?? null } : {}),
    };
  }

  /** Saves the valid rows of a preview in one transaction. Teachers' and guardians' one-time codes are returned once, never stored in clear. */
  async commit(schoolId: string, adminId: string, id: string) {
    const imp = await this.prisma.withSchool(schoolId, (tx) => tx.import.findUnique({ where: { id } }));
    if (!imp) throw new AppError(404, 'NOT_FOUND', 'Import not found');
    // Claim it: of two simultaneous saves only one gets count === 1.
    const claimed = await this.prisma.withSchool(schoolId, (tx) =>
      tx.import.updateMany({ where: { id, status: 'preview' }, data: { status: 'committing' } }),
    );
    if (claimed.count !== 1) throw new AppError(409, 'IMPORT_NOT_READY', 'This import is not waiting to be saved');
    const valid = (imp.preview as Preview | null)?.valid as { students: StudentRow[]; teachers: TeacherRow[] } | undefined;
    try {
      return await this.prisma.withSchool(
        schoolId,
        async (tx) => {
          const result = await commitRows(tx, schoolId, adminId, valid?.students ?? [], valid?.teachers ?? []);
          const { setup_codes: _g, teacher_codes: _t, ...counts } = result;
          await tx.import.update({ where: { id }, data: { status: 'done', preview: counts } });
          return result;
        },
        { timeout: 120_000 },
      );
    } catch (e) {
      await this.prisma.withSchool(schoolId, (tx) => tx.import.updateMany({ where: { id, status: 'committing' }, data: { status: 'preview' } }));
      throw e;
    }
  }

  private fail(d: JobData, fatal: string, detail?: string) {
    return this.prisma.withSchool(d.schoolId, (tx) =>
      tx.import.updateMany({ where: { id: d.importId }, data: { status: 'failed', preview: { fatal, ...(detail ? { detail } : {}) } } }),
    );
  }

  private async parse(d: JobData) {
    const imp = await this.prisma.withSchool(d.schoolId, (tx) => tx.import.findUnique({ where: { id: d.importId } }));
    if (!imp) return;
    const buf = await this.files.get(imp.file_key);
    if (!buf) {
      await this.fail(d, 'FILE_MISSING');
      return;
    }
    const halaqat = await this.prisma.withSchool(d.schoolId, async (tx) => {
      const hs = await tx.halaqa.findMany({ where: { status: 'active' } });
      const open = await tx.enrollment.groupBy({ by: ['halaqa_id'], where: { to_date: null }, _count: { _all: true } });
      const counts = new Map(open.map((o) => [o.halaqa_id, o._count._all]));
      return new Map<string, HalaqaInfo>(hs.map((h) => [h.name, { id: h.id, max: h.max_students, current: counts.get(h.id) ?? 0 }]));
    });
    const r = await parseWorkbook(buf, halaqat);
    if ('fatal' in r) {
      await this.fail(d, r.fatal, r.detail);
      return;
    }
    const guardians = new Set(r.students.map((s) => s.guardian?.phone).filter(Boolean));
    const preview = {
      valid_count: r.students.length,
      teacher_valid_count: r.teachers.length,
      guardian_count: guardians.size,
      errors: r.errors.slice(0, MAX_ERRORS_SHOWN),
      valid: { students: r.students, teachers: r.teachers },
    };
    await this.prisma.withSchool(d.schoolId, (tx) =>
      tx.import.update({ where: { id: d.importId }, data: { status: 'preview', preview, row_count: r.rowCount, error_count: r.errorRows } }),
    );
  }
}
