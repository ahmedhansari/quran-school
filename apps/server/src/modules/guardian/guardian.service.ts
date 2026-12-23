import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService, type Tx } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { addDays, localTime } from '../notifications/local-time.js';
import { effectiveEvents } from '../progress/next-range.js';
import { computeProgress } from '../progress/progress.js';
import { ProgressService } from '../progress/progress.service.js';

const TIMELINE_DAYS = 60;
const PROGRESS_WEEKS = 12;
const notFound = () => new AppError(404, 'NOT_FOUND', 'Not found');

/** Everything here is limited to the caller's own children, and never compares them with anyone. */
@Injectable()
export class GuardianService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly progressService: ProgressService,
  ) {}

  private async childIds(tx: Tx, user: AuthUser) {
    return (await tx.guardianLink.findMany({ where: { guardian_user_id: user.id }, select: { student_id: true } })).map((l) => l.student_id);
  }

  private async own(tx: Tx, user: AuthUser, studentId: string) {
    if (!(await this.childIds(tx, user)).includes(studentId)) throw notFound();
  }

  children(schoolId: string, user: AuthUser) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const ids = await this.childIds(tx, user);
      const students = await tx.student.findMany({ where: { id: { in: ids } }, select: { id: true, full_name: true }, orderBy: { full_name: 'asc' } });
      const enrolled = await tx.enrollment.findMany({ where: { student_id: { in: ids }, to_date: null }, select: { student_id: true, halaqa_id: true } });
      const halaqat = new Map((await tx.halaqa.findMany({ where: { id: { in: enrolled.map((e) => e.halaqa_id) } }, select: { id: true, name: true } })).map((h) => [h.id, h.name]));
      return { items: students.map((s) => ({ ...s, halaqa_name: halaqat.get(enrolled.find((e) => e.student_id === s.id)?.halaqa_id ?? '') ?? null })) };
    });
  }

  timeline(schoolId: string, user: AuthUser, studentId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      await this.own(tx, user, studentId);
      const { timezone, mushaf_edition_id } = await tx.school.findUniqueOrThrow({ where: { id: schoolId } });
      const names = new Map((await tx.surah.findMany({ select: { number: true, name_ar: true } })).map((s) => [s.number, s.name_ar]));
      const rows = await tx.recitationEvent.findMany({ where: { student_id: studentId, mushaf_edition_id } });
      const byId = new Map(rows.map((r) => [r.id, r]));
      // Tags and note of the latest correction, if any, otherwise of the original.
      const latest = new Map(rows.filter((r) => r.type === 'correction').sort((a, b) => a.recorded_at.getTime() - b.recorded_at.getTime()).map((r) => [r.corrects_event_id!, r]));
      const events = (await this.progressService.eventsOf(tx, [studentId])).get(studentId)!;

      const days = new Map<string, { date: string; attendance: { slot: number; status: string }[]; recitations: object[] }>();
      const day = (date: string) => {
        let d = days.get(date);
        if (!d) days.set(date, (d = { date, attendance: [], recitations: [] }));
        return d;
      };
      for (const a of events.attendance.sort((x, y) => x.slot - y.slot)) day(a.date).attendance.push({ slot: a.slot, status: a.status });
      for (const e of effectiveEvents(events.recitations)) {
        const details = latest.get(e.id) ?? byId.get(e.id);
        day(localTime(new Date(e.recorded_at), timezone).date).recitations.push({
          type: e.type,
          from_surah: e.from[0],
          from_ayah: e.from[1],
          from_surah_name: names.get(e.from[0]) ?? null,
          to_surah: e.to[0],
          to_ayah: e.to[1],
          to_surah_name: names.get(e.to[0]) ?? null,
          grade: e.grade,
          note: details?.note ?? null,
          error_tags: details?.error_tags ?? [],
        });
      }
      return { days: [...days.values()].sort((a, b) => b.date.localeCompare(a.date)).slice(0, TIMELINE_DAYS) };
    });
  }

  progress(schoolId: string, user: AuthUser, studentId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      await this.own(tx, user, studentId);
      const { timezone } = await tx.school.findUniqueOrThrow({ where: { id: schoolId } });
      const ayahs = await this.progressService.ayahsOf(tx, schoolId);
      const events = (await this.progressService.eventsOf(tx, [studentId])).get(studentId)!;
      const dated = events.recitations.map((e) => ({ e, date: localTime(new Date(e.recorded_at), timezone).date }));
      const today = localTime(new Date(), timezone).date;
      const first = dated.map((d) => d.date).sort()[0];
      const weeks = [];
      for (let i = PROGRESS_WEEKS - 1; i >= 0 && first; i--) {
        const end = addDays(today, -7 * i);
        if (end < first) continue;
        const p = computeProgress(ayahs, dated.filter((d) => d.date <= end).map((d) => d.e), []);
        weeks.push({ week_end: end, total_pages: p.total_pages, solid_pages: p.solid_pages });
      }
      const now = computeProgress(ayahs, events.recitations, []);
      return { total_pages: now.total_pages, solid_pages: now.solid_pages, weeks };
    });
  }

  prefs(schoolId: string, user: AuthUser) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const pref = await tx.guardianNotificationPref.findUnique({ where: { guardian_user_id_school_id: { guardian_user_id: user.id, school_id: schoolId } } });
      return { frequency: pref?.frequency ?? 'daily' };
    });
  }

  setPrefs(schoolId: string, user: AuthUser, frequency: 'daily' | 'weekly' | 'off') {
    return this.prisma.withSchool(schoolId, async (tx) => {
      await tx.guardianNotificationPref.upsert({
        where: { guardian_user_id_school_id: { guardian_user_id: user.id, school_id: schoolId } },
        create: { guardian_user_id: user.id, school_id: schoolId, frequency },
        update: { frequency },
      });
      return { frequency };
    });
  }

  notifications(schoolId: string, user: AuthUser) {
    return this.prisma.withSchool(schoolId, async (tx) => ({
      items: await tx.notification.findMany({
        // A link that was removed takes its notifications out of view with it.
        where: { user_id: user.id, student_id: { in: await this.childIds(tx, user) } },
        select: { id: true, kind: true, student_id: true, data: true, created_at: true, read_at: true },
        orderBy: [{ created_at: 'desc' }, { id: 'desc' }],
        take: 100,
      }),
    }));
  }

  markRead(schoolId: string, user: AuthUser, id: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const { count } = await tx.notification.updateMany({ where: { id, user_id: user.id }, data: { read_at: new Date() } });
      if (!count) throw notFound();
      return { id };
    });
  }
}
