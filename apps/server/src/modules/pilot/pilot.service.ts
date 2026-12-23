import { Injectable, Logger } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { reportError } from '../../common/telemetry/report.js';

/** SC-013: more than this share of refused records raises an alert. */
export const FAILURE_LIMIT = 0.01;

@Injectable()
export class PilotService {
  private readonly log = new Logger(PilotService.name);

  constructor(private readonly prisma: PrismaService) {}

  private school(schoolId: string, date: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const day = new Date(date);
      const school = await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { name: true } });
      const stats = await tx.syncDailyStat.findUnique({ where: { school_id_day: { school_id: schoolId, day } } });
      const [recorded] = await tx.$queryRaw<{ n: number }[]>`
        SELECT count(*)::int AS n FROM (
          SELECT halaqa_id FROM attendance_events WHERE session_date = ${date}::date
          UNION
          SELECT halaqa_id FROM recitation_events WHERE recorded_at >= ${date}::date AND recorded_at < ${date}::date + 1
        ) h`;
      const events = stats?.events ?? 0;
      const rejected = stats?.rejected ?? 0;
      return {
        school_id: schoolId,
        name: school.name,
        halaqat: await tx.halaqa.count(),
        halaqat_recorded: recorded.n,
        events,
        rejected,
        failure_rate: events ? Math.round((rejected / events) * 10000) / 10000 : null,
      };
    });
  }

  /** T271: one line per school for the internal panel. */
  async report(date: string | undefined) {
    if (!date || !/^\d{4}-\d{2}-\d{2}$/.test(date) || Number.isNaN(Date.parse(date))) {
      throw new AppError(422, 'VALIDATION_FAILED', 'Invalid date', [{ field: 'date' }]);
    }
    const ids = await this.prisma.client.$queryRaw<{ id: string }[]>`SELECT id::text FROM job_schools()`;
    const schools = [];
    for (const { id } of ids) schools.push(await this.school(id, date));
    return { date, schools };
  }

  /** T272: tells the operators when a school's refused records pass the limit. */
  async alert(schoolId: string, date: string) {
    const s = await this.school(schoolId, date);
    if (s.failure_rate === null || s.failure_rate <= FAILURE_LIMIT) return false;
    const message = `sync failures ${(s.failure_rate * 100).toFixed(1)}% on ${date} for school ${schoolId}`;
    this.log.error(message);
    reportError(new Error(message));
    return true;
  }
}
