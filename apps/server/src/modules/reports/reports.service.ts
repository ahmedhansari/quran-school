import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { DashboardService } from '../dashboard/dashboard.service.js';
import { visibleHalaqaIds } from '../halaqat/halaqat.service.js';
import { addDays } from '../notifications/local-time.js';

const MAX_DAYS = 366;
const DATE_RE = /^(\d{4})-(\d{2})-(\d{2})$/;
const notFound = (what: string) => new AppError(404, 'NOT_FOUND', `${what} not found`);

function period(from: unknown, to: unknown) {
  const bad = (field: string) => new AppError(422, 'VALIDATION_FAILED', `Invalid ${field}`, [{ field }]);
  const valid = (v: unknown): v is string => {
    const m = typeof v === 'string' ? DATE_RE.exec(v) : null;
    return !!m && new Date(Date.UTC(+m[1], +m[2] - 1, +m[3])).toISOString().slice(0, 10) === v;
  };
  if (!valid(from)) throw bad('from');
  if (!valid(to)) throw bad('to');
  if (from > to) throw bad('to');
  if (Date.parse(to) - Date.parse(from) > (MAX_DAYS - 1) * 86_400_000) throw bad('to');
  return { from, to };
}

@Injectable()
export class ReportsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly dashboard: DashboardService,
  ) {}

  halaqa(schoolId: string, user: AuthUser, halaqaId: string, rawFrom: string, rawTo: string) {
    const { from, to } = period(rawFrom, rawTo);
    return this.prisma.withSchool(
      schoolId,
      async (tx) => {
        const visible = await visibleHalaqaIds(tx, user, schoolId);
        const halaqa = await tx.halaqa.findUnique({ where: { id: halaqaId } });
        if (!halaqa || (visible && !visible.includes(halaqaId))) throw notFound('Halaqa');
        const school = await tx.school.findUniqueOrThrow({ where: { id: schoolId } });
        // The same computation as the dashboard, so the printed figures cannot drift from the screen.
        const { halaqat, students } = await this.dashboard.compute(tx, schoolId, [halaqaId], school.timezone, from, to);
        const { id: _id, ...numbers } = halaqat[0]!;
        return {
          halaqa_id: halaqaId, halaqa_name: halaqa.name, from, to, generated_at: new Date().toISOString(), ...numbers,
          struggling: students.filter((s) => s.reason).map((s) => ({ student_id: s.student_id, name: s.name, reasons: s.reason!.split(',') })),
          students: students.map((s) => ({ student_id: s.student_id, name: s.name, solid_pages: s.solid })),
        };
      },
      { timeout: 30_000 },
    );
  }

  /** One teacher alone: there is deliberately no table that ranks teachers (FR-072b). */
  teacher(schoolId: string, user: AuthUser, userId: string, rawFrom: string, rawTo: string) {
    const { from, to } = period(rawFrom, rawTo);
    return this.prisma.withSchool(
      schoolId,
      async (tx) => {
        const m = await tx.membership.findFirst({ where: { user_id: userId, school_id: schoolId, role: 'teacher' }, include: { user: { select: { display_name: true } } } });
        if (!m) throw notFound('Teacher');
        const visible = await visibleHalaqaIds(tx, user, schoolId);
        const taught = (await tx.halaqaTeacher.findMany({ where: { membership_id: m.id } })).map((t) => t.halaqa_id);
        const ids = visible ? taught.filter((id) => visible.includes(id)) : taught;
        if (visible && taught.length && !ids.length) throw notFound('Teacher');
        const school = await tx.school.findUniqueOrThrow({ where: { id: schoolId } });
        const halaqat = await tx.halaqa.findMany({ where: { id: { in: ids } }, select: { id: true, name: true }, orderBy: [{ name: 'asc' }, { id: 'asc' }] });
        const computed = ids.length ? await this.dashboard.compute(tx, schoolId, halaqat.map((h) => h.id), school.timezone, from, to) : { halaqat: [] };
        const names = new Map(halaqat.map((h) => [h.id, h.name]));

        // Study days in the period, in the school's calendar, and those on which this teacher recorded anything.
        const days: string[] = [];
        for (let d = from; d <= to; d = addDays(d, 1)) if (school.study_days.includes(new Date(`${d}T00:00:00Z`).getUTCDay())) days.push(d);
        const recorded = new Set(
          (await tx.$queryRaw<{ d: string }[]>`
            SELECT DISTINCT to_char(recorded_at AT TIME ZONE ${school.timezone}, 'YYYY-MM-DD') AS d
              FROM recitation_events
             WHERE teacher_membership_id = ${m.id}::uuid AND recorded_at >= ${new Date(`${addDays(from, -1)}T00:00:00Z`)}`).map((r) => r.d),
        );
        const recordedDays = days.filter((d) => recorded.has(d)).length;
        return {
          teacher_user_id: userId, teacher_name: m.user.display_name, from, to, generated_at: new Date().toISOString(),
          study_days: days.length, recorded_days: recordedDays, recorded_ratio: days.length ? Math.round((recordedDays / days.length) * 10_000) / 10_000 : null,
          halaqat: computed.halaqat.map(({ id, ...numbers }) => ({ halaqa_id: id, halaqa_name: names.get(id) ?? '', ...numbers })),
        };
      },
      { timeout: 30_000 },
    );
  }
}
