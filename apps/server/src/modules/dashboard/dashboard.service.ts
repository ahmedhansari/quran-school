import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService, type Tx } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { visibleHalaqaIds } from '../halaqat/halaqat.service.js';
import { addDays, localTime } from '../notifications/local-time.js';
import { effectiveEvents } from '../progress/next-range.js';
import { computeProgress } from '../progress/progress.js';
import { ProgressService } from '../progress/progress.service.js';
import { effectiveIn, indicators, type IndicatorAttendance, type IndicatorEvent, pageWeights } from './indicators.js';

const DAYS = { '7d': 7, '30d': 30 } as const;
export type RangeName = keyof typeof DAYS;
const sum = (values: number[]) => Math.round(values.reduce((a, b) => a + b, 0) * 100) / 100;

@Injectable()
export class DashboardService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly progress: ProgressService,
  ) {}

  /** Events and roll calls of these halaqat in [from, to], in the school's own calendar. */
  private async period(tx: Tx, halaqaIds: string[], timeZone: string, from: string, to: string) {
    // A day earlier covers any timezone; the exact dates are filtered below.
    const rows = await tx.recitationEvent.findMany({
      where: { halaqa_id: { in: halaqaIds }, recorded_at: { gte: new Date(`${addDays(from, -1)}T00:00:00Z`) } },
      select: { id: true, student_id: true, halaqa_id: true, type: true, from_surah: true, from_ayah: true, to_surah: true, to_ayah: true, grade: true, recorded_at: true, corrects_event_id: true },
    });
    const format = new Intl.DateTimeFormat('en-CA', { timeZone, year: 'numeric', month: '2-digit', day: '2-digit' });
    const events: IndicatorEvent[] = rows.map((e) => ({
      id: e.id,
      student_id: e.student_id,
      halaqa_id: e.halaqa_id,
      type: e.type,
      from: [e.from_surah, e.from_ayah],
      to: [e.to_surah, e.to_ayah],
      grade: e.grade,
      recorded_at: e.recorded_at.toISOString(),
      corrects_event_id: e.corrects_event_id,
      date: format.format(e.recorded_at),
    }));
    const attendance = await tx.$queryRaw<IndicatorAttendance[]>`
      SELECT halaqa_id::text, status::text FROM attendance_current
       WHERE halaqa_id = ANY(${halaqaIds}::uuid[]) AND session_date BETWEEN ${from}::date AND ${to}::date`;
    return { events: effectiveIn(events, from, to), attendance };
  }

  /** Current standing of the students enrolled in these halaqat. */
  private async standing(tx: Tx, halaqaIds: string[]) {
    return tx.$queryRaw<{ student_id: string; halaqa_id: string; name: string; solid: number; reason: string | null }[]>`
      SELECT e.student_id::text, e.halaqa_id::text, s.full_name AS name, COALESCE(p.solid_pages, 0)::float AS solid, p.struggling_reason AS reason
        FROM enrollments e
        JOIN students s ON s.id = e.student_id
        LEFT JOIN student_progress p ON p.student_id = e.student_id
       WHERE e.halaqa_id = ANY(${halaqaIds}::uuid[]) AND e.to_date IS NULL
       ORDER BY s.full_name, e.student_id`;
  }

  /** The indicators of a period for the whole selection and for each halaqa. */
  async compute(tx: Tx, schoolId: string, halaqaIds: string[], timeZone: string, from: string, to: string) {
    const pages = pageWeights(await this.progress.ayahsOf(tx, schoolId));
    const { events, attendance } = await this.period(tx, halaqaIds, timeZone, from, to);
    const students = await this.standing(tx, halaqaIds);
    const group = <T extends { halaqa_id: string }>(rows: T[]) => {
      const by = new Map<string, T[]>();
      for (const row of rows) (by.get(row.halaqa_id) ?? by.set(row.halaqa_id, []).get(row.halaqa_id)!).push(row);
      return by;
    };
    const [e, a, s] = [group(events), group(attendance), group(students)];
    const halaqat = halaqaIds.map((id) => ({
      id,
      ...indicators(e.get(id) ?? [], a.get(id) ?? [], pages),
      solid_pages: sum((s.get(id) ?? []).map((x) => x.solid)),
      struggling_count: (s.get(id) ?? []).filter((x) => x.reason).length,
    }));
    const total = {
      ...indicators(events, attendance, pages),
      solid_pages: sum(students.map((x) => x.solid)),
      struggling_count: students.filter((x) => x.reason).length,
    };
    return { total, halaqat, students };
  }

  async get(schoolId: string, user: AuthUser, id: string, range: RangeName, halaqaId?: string) {
    const notFound = () => new AppError(404, 'NOT_FOUND', 'Not found');
    if (id.toLowerCase() !== schoolId) throw notFound();
    return this.prisma.withSchool(
      schoolId,
      async (tx) => {
        const visible = await visibleHalaqaIds(tx, user, schoolId);
        const all = await tx.halaqa.findMany({ where: visible ? { id: { in: visible } } : {}, select: { id: true, name: true }, orderBy: [{ name: 'asc' }, { id: 'asc' }] });
        const chosen = halaqaId ? all.filter((h) => h.id === halaqaId.toLowerCase()) : all;
        if (halaqaId && !chosen.length) throw notFound();
        const school = await tx.school.findUniqueOrThrow({ where: { id: schoolId } });
        const to = localTime(new Date(), school.timezone).date;
        const from = addDays(to, 1 - DAYS[range]);
        const names = new Map(chosen.map((h) => [h.id, h.name]));
        const { total, halaqat, students } = await this.compute(tx, schoolId, chosen.map((h) => h.id), school.timezone, from, to);
        // The nightly rows of the whole school belong only to someone who sees all of it.
        const curve = visible && !halaqaId ? [] : await tx.dailySchoolStat.findMany({
          where: { halaqa_id: halaqaId ?? null, stat_date: { gte: new Date(from), lte: new Date(to) } },
          orderBy: { stat_date: 'asc' },
        });
        return {
          range,
          from,
          to,
          generated_at: new Date().toISOString(),
          ...total,
          struggling: students.filter((x) => x.reason).map((x) => ({ student_id: x.student_id, name: x.name, halaqa_name: names.get(x.halaqa_id), reasons: x.reason!.split(',') })),
          halaqat: halaqat.map((h) => ({ name: names.get(h.id), ...h })),
          curve: curve.map((c) => ({
            date: c.stat_date.toISOString().slice(0, 10),
            attendance_rate: c.attendance_rate === null ? null : Number(c.attendance_rate),
            new_pages: Number(c.new_pages),
            solid_pages: Number(c.solid_pages),
          })),
        };
      },
      { timeout: 30_000 },
    );
  }

  /** The last 30 days of one student, for the printed report (FR-071). */
  async report(schoolId: string, user: AuthUser, studentId: string) {
    const notFound = () => new AppError(404, 'NOT_FOUND', 'Student not found');
    return this.prisma.withSchool(schoolId, async (tx) => {
      const visible = await visibleHalaqaIds(tx, user, schoolId);
      const student = await tx.student.findFirst({ where: { id: studentId }, select: { full_name: true } });
      const enrolled = await tx.enrollment.findFirst({
        where: { student_id: studentId, to_date: null, ...(visible ? { halaqa_id: { in: visible } } : {}) },
        select: { halaqa_id: true },
      });
      // A student between halaqat is only visible to someone who sees the whole school.
      if (!student || (visible && !enrolled)) throw notFound();
      const school = await tx.school.findUniqueOrThrow({ where: { id: schoolId } });
      const halaqa = enrolled ? await tx.halaqa.findUnique({ where: { id: enrolled.halaqa_id }, select: { name: true } }) : null;
      const to = localTime(new Date(), school.timezone).date;
      const from = addDays(to, -29);
      const events = (await this.progress.eventsOf(tx, [studentId])).get(studentId)!;
      const progress = computeProgress(await this.progress.ayahsOf(tx, schoolId), events.recitations, events.attendance);
      const names = new Map((await tx.surah.findMany({ select: { number: true, name_ar: true } })).map((s) => [s.number, s.name_ar]));
      const attendance = { present: 0, absent: 0, late: 0, excused: 0 };
      for (const a of events.attendance) if (a.date >= from && a.date <= to) attendance[a.status]++;
      const recitations = effectiveEvents(events.recitations)
        .map((e) => ({
          date: localTime(new Date(e.recorded_at), school.timezone).date,
          type: e.type,
          from_surah_name: names.get(e.from[0]) ?? String(e.from[0]),
          from_ayah: e.from[1],
          to_surah_name: names.get(e.to[0]) ?? String(e.to[0]),
          to_ayah: e.to[1],
          grade: e.grade,
        }))
        .filter((e) => e.date >= from && e.date <= to);
      return {
        school_name: school.name,
        student_name: student.full_name,
        halaqa_name: halaqa?.name ?? null,
        from,
        to,
        total_pages: progress.total_pages,
        solid_pages: progress.solid_pages,
        attendance,
        recitations,
      };
    });
  }

  /** T261: stores one day's indicators for every halaqa and for the school. Does nothing if already stored. */
  async storeDay(schoolId: string, date: string) {
    const ids = await this.prisma.withSchool(schoolId, async (tx) => {
      if (await tx.dailySchoolStat.findFirst({ where: { stat_date: new Date(date), halaqa_id: null } })) return null;
      return (await tx.studentProgress.findMany({ select: { student_id: true } })).map((p) => p.student_id);
    });
    if (!ids) return false;
    // Absences and the passing of days can change who is struggling, so everyone is recounted nightly (T224).
    await this.progress.recompute(schoolId, ids);
    await this.prisma.withSchool(
      schoolId,
      async (tx) => {
        const school = await tx.school.findUniqueOrThrow({ where: { id: schoolId } });
        const halaqaIds = (await tx.halaqa.findMany({ select: { id: true } })).map((h) => h.id);
        const { total, halaqat } = await this.compute(tx, schoolId, halaqaIds, school.timezone, date, date);
        await tx.dailySchoolStat.createMany({
          data: [{ id: null, ...total }, ...halaqat].map(({ id, ...values }) => ({ school_id: schoolId, halaqa_id: id, stat_date: new Date(date), ...values })),
        });
      },
      { timeout: 60_000 },
    );
    return true;
  }
}
