import { Injectable, Logger, type OnModuleDestroy, type OnModuleInit } from '@nestjs/common';
import { Queue, Worker } from 'bullmq';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { newRedis, queuePrefix } from '../../common/queue/redis.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';

/** FR-073b: a group smaller than this shows no figures, so nobody can be picked out. */
export const MIN_GROUP = 5;
const MAX_DAYS = 366;
const DATE_RE = /^(\d{4})-(\d{2})-(\d{2})$/;

type Row = { school_id: string; name: string; students: number; attendance_rate: string | null; new_pages: string | null; solid_pages: string | null; review_success_rate: string | null };
const num = (v: string | null) => (v === null ? null : Number(v));

@Injectable()
export class OrgStatsService implements OnModuleInit, OnModuleDestroy {
  private readonly log = new Logger(OrgStatsService.name);
  private queue?: Queue;
  private worker?: Worker;

  constructor(private readonly prisma: PrismaService) {}

  /** 04:00 server time, after the schools' own nightly figures (02:00 local), where the app asks for it (ORG_STATS_SCHEDULE=on). */
  async onModuleInit() {
    if (process.env.ORG_STATS_SCHEDULE !== 'on') return;
    const prefix = queuePrefix();
    this.queue = new Queue('org-stats', { connection: newRedis(), prefix });
    this.queue.on('error', (e) => this.log.error(`queue: ${e.message}`));
    this.worker = new Worker('org-stats', async () => this.collect(new Date(Date.now() - 86_400_000).toISOString().slice(0, 10)), { connection: newRedis(), prefix });
    this.worker.on('error', (e) => this.log.error(`worker: ${e.message}`));
    await this.queue.upsertJobScheduler('daily', { pattern: '0 4 * * *' }, { name: 'collect' });
  }
  async onModuleDestroy() {
    await this.worker?.close();
    await this.queue?.close();
  }

  /** Copies one day's school-level figures into the organisation table. Safe to run again for the same day. */
  async collect(date: string): Promise<number> {
    const [r] = await this.prisma.client.$queryRaw<{ n: number }[]>`SELECT org_stats_collect(${date}::date) AS n`;
    return r?.n ?? 0;
  }

  async stats(orgId: string, user: AuthUser, from: string, to: string) {
    const bad = (field: string) => new AppError(422, 'VALIDATION_FAILED', `Invalid ${field}`, [{ field }]);
    const valid = (v: unknown): v is string => {
      const m = typeof v === 'string' ? DATE_RE.exec(v) : null;
      return !!m && new Date(Date.UTC(+m[1], +m[2] - 1, +m[3])).toISOString().slice(0, 10) === v;
    };
    // The organisation is checked first, so an outsider learns nothing, not even whether the dates were valid.
    if (!(await this.prisma.client.organization.findUnique({ where: { id: orgId } }))) throw new AppError(404, 'NOT_FOUND', 'Organization not found');
    if (!user.isPlatformAdmin && !(await this.prisma.client.orgMembership.findUnique({ where: { user_id_organization_id: { user_id: user.id, organization_id: orgId } } }))) {
      throw new AppError(404, 'NOT_FOUND', 'Organization not found');
    }
    if (!valid(from)) throw bad('from');
    if (!valid(to)) throw bad('to');
    if (from > to || Date.parse(to) - Date.parse(from) > (MAX_DAYS - 1) * 86_400_000) throw bad('to');

    const rows = await this.prisma.client.$queryRaw<Row[]>`SELECT * FROM org_stats_report(${orgId}::uuid, ${from}::date, ${to}::date)`;
    const schools = rows.map((r) =>
      r.students < MIN_GROUP
        ? { school_id: r.school_id, name: r.name, suppressed: true, students: null, attendance_rate: null, new_pages: null, solid_pages: null, review_success_rate: null }
        : {
            school_id: r.school_id, name: r.name, suppressed: false, students: r.students, attendance_rate: num(r.attendance_rate),
            new_pages: num(r.new_pages), solid_pages: num(r.solid_pages), review_success_rate: num(r.review_success_rate),
          },
    );
    // The total counts only the schools that are shown, so it cannot be subtracted to reveal a hidden one.
    const shown = schools.filter((s) => !s.suppressed);
    const sum = (f: (s: (typeof shown)[number]) => number | null) => shown.reduce((n, s) => n + (f(s) ?? 0), 0);
    return {
      organization_id: orgId, from, to,
      schools,
      total: { schools: shown.length, students: sum((s) => s.students), new_pages: Math.round(sum((s) => s.new_pages) * 100) / 100, solid_pages: Math.round(sum((s) => s.solid_pages) * 100) / 100 },
    };
  }
}
