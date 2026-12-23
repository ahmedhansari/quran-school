import { Injectable, Logger, type OnModuleDestroy, type OnModuleInit } from '@nestjs/common';
import { Queue, Worker } from 'bullmq';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { newRedis, queuePrefix } from '../../common/queue/redis.js';
import { PilotService } from '../pilot/pilot.service.js';
import { DashboardService } from '../dashboard/dashboard.service.js';
import { ProgressService } from '../progress/progress.service.js';
import { effectiveEvents } from '../progress/next-range.js';
import { addDays, localTime } from './local-time.js';
import { type NewNotification, NotificationsService } from './notifications.service.js';
import { PushSender } from './push-sender.js';

const QUEUE = 'school-jobs';
const NIGHTLY_MINUTE = 2 * 60;

/**
 * Work that happens at a school's own time. `run` is safe to repeat at any moment: everything it makes has a
 * natural key. In production it is called every 15 minutes (SCHOOL_JOBS_SCHEDULE=on).
 */
@Injectable()
export class SchoolJobsService implements OnModuleInit, OnModuleDestroy {
  private readonly log = new Logger(SchoolJobsService.name);
  private queue?: Queue;
  private worker?: Worker;

  constructor(
    private readonly prisma: PrismaService,
    private readonly progress: ProgressService,
    private readonly notifications: NotificationsService,
    private readonly push: PushSender,
    private readonly dashboard: DashboardService,
    private readonly pilot: PilotService,
  ) {}

  async onModuleInit() {
    if (process.env.SCHOOL_JOBS_SCHEDULE !== 'on') return;
    const prefix = queuePrefix();
    this.queue = new Queue(QUEUE, { connection: newRedis(), prefix });
    this.queue.on('error', (e) => this.log.error(`queue: ${e.message}`));
    this.worker = new Worker(QUEUE, () => this.run(), { connection: newRedis(), prefix });
    this.worker.on('error', (e) => this.log.error(`worker: ${e.message}`));
    await this.queue.upsertJobScheduler('quarter-hour', { pattern: '*/15 * * * *' }, { name: 'tick' });
  }

  async onModuleDestroy() {
    await this.worker?.close();
    await this.queue?.close();
  }

  /** `only` narrows the run to some schools (tests, or repairing one school by hand). */
  async run(now = new Date(), only?: string[]) {
    const schools = await this.prisma.client.$queryRaw<{ id: string }[]>`SELECT id::text FROM job_schools()`;
    for (const { id } of schools.filter((s) => !only || only.includes(s.id))) {
      try {
        await this.nightly(id, now);
        await this.summaries(id, now);
      } catch (e) {
        // One school's failure must not stop the others; the next tick tries again.
        this.log.error(`school ${id}: ${(e as Error).message}`);
      }
    }
  }

  /** From 02:00 at the school: yesterday's indicators (US5). */
  private async nightly(schoolId: string, now: Date) {
    const school = await this.prisma.withSchool(schoolId, (tx) => tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { timezone: true } }));
    const local = localTime(now, school.timezone);
    if (local.minutes < NIGHTLY_MINUTE) return;
    const yesterday = addDays(local.date, -1);
    // Only the run that stores the day raises the alert, so it is raised once.
    if (await this.dashboard.storeDay(schoolId, yesterday)) await this.pilot.alert(schoolId, yesterday);
  }

  /** FR-050: a daily summary at the school's summary time, and a weekly one on its summary day. */
  private async summaries(schoolId: string, now: Date) {
    const created = await this.prisma.withSchool(schoolId, async (tx) => {
      if (!(await this.notifications.enabled(tx, schoolId))) return [];
      const school = await tx.school.findUniqueOrThrow({ where: { id: schoolId } });
      const local = localTime(now, school.timezone);
      const due = school.weekly_summary_time.getUTCHours() * 60 + school.weekly_summary_time.getUTCMinutes();
      if (local.minutes < due) return [];

      const links = await tx.guardianLink.findMany();
      const prefs = new Map((await tx.guardianNotificationPref.findMany()).map((p) => [p.guardian_user_id, p.frequency]));
      const wanted = links.filter((l) => {
        const frequency = prefs.get(l.guardian_user_id) ?? 'daily';
        return frequency === 'daily' || (frequency === 'weekly' && local.weekday === school.weekly_summary_day);
      });
      if (!wanted.length) return [];
      const ids = [...new Set(wanted.map((l) => l.student_id))];
      const events = await this.progress.eventsOf(tx, ids);
      const names = new Map((await tx.student.findMany({ where: { id: { in: ids } }, select: { id: true, full_name: true } })).map((s) => [s.id, s.full_name]));

      const rows: NewNotification[] = [];
      for (const link of wanted) {
        const kind = (prefs.get(link.guardian_user_id) ?? 'daily') === 'weekly' ? 'weekly' : 'daily';
        const since = kind === 'weekly' ? addDays(local.date, -6) : local.date;
        const inPeriod = (date: string) => date >= since && date <= local.date;
        const own = events.get(link.student_id)!;
        const attendance = own.attendance.filter((a) => inPeriod(a.date));
        const recitations = effectiveEvents(own.recitations).filter((e) => inPeriod(localTime(new Date(e.recorded_at), school.timezone).date));
        if (!attendance.length && !recitations.length) continue;
        const count = (status: string) => attendance.filter((a) => a.status === status).length;
        rows.push({
          user_id: link.guardian_user_id,
          student_id: link.student_id,
          kind,
          dedupe_key: `${kind}:${link.student_id}:${local.date}`,
          data: {
            student_name: names.get(link.student_id),
            date: local.date,
            present: count('present') + count('late'),
            absent: count('absent'),
            recitations: recitations.length,
          },
        });
      }
      return this.notifications.deliver(tx, schoolId, rows);
    });
    await this.push.send(created.map((c) => ({ user_id: c.user_id, kind: c.kind, data: c.data as Record<string, unknown> })));
  }
}
