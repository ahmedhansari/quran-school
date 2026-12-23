import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { addDays, localTime } from '../notifications/local-time.js';
import type { MarkDto } from './staff-attendance.controller.js';

const STAFF = ['school_admin', 'supervisor', 'teacher'] as const;
const CLOCK_TOLERANCE_MS = 5 * 60_000;
const invalid = (field: string) => new AppError(422, 'VALIDATION_FAILED', `Invalid ${field}`, [{ field }]);
const validDate = (v: string) => /^\d{4}-\d{2}-\d{2}$/.test(v) && new Date(`${v}T00:00:00Z`).toISOString().slice(0, 10) === v;

/** The standing status of each (person, day): the latest `recorded_at`, ties broken by id. */
const latest = <T extends { membership_id: string; session_date: Date; recorded_at: Date; id: string }>(rows: T[]) => {
  const best = new Map<string, T>();
  for (const r of rows) {
    const k = `${r.membership_id}|${r.session_date.toISOString().slice(0, 10)}`;
    const cur = best.get(k);
    if (!cur || r.recorded_at > cur.recorded_at || (+r.recorded_at === +cur.recorded_at && r.id > cur.id)) best.set(k, r);
  }
  return [...best.values()];
};

@Injectable()
export class StaffAttendanceService {
  constructor(private readonly prisma: PrismaService) {}

  day(schoolId: string, date?: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const school = await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { timezone: true } });
      const d = date ?? localTime(new Date(), school.timezone).date;
      if (!validDate(d)) throw invalid('date');
      const members = await tx.membership.findMany({ where: { role: { in: [...STAFF] }, status: 'active' }, include: { user: { select: { display_name: true } } } });
      const events = latest(await tx.staffAttendanceEvent.findMany({ where: { session_date: new Date(d) } }));
      const status = new Map(events.map((e) => [e.membership_id, e.status]));

      // Anyone who recorded a recitation, or took the roll of a halaqa they teach, that local day.
      const start = new Date(`${addDays(d, -1)}T00:00:00Z`);
      const sameDay = (at: Date) => localTime(at, school.timezone).date === d;
      const recitations = await tx.recitationEvent.findMany({ where: { recorded_at: { gte: start, lt: new Date(`${addDays(d, 2)}T00:00:00Z`) } }, select: { teacher_membership_id: true, recorded_at: true } });
      const rolls = await tx.attendanceEvent.findMany({ where: { recorded_at: { gte: start, lt: new Date(`${addDays(d, 2)}T00:00:00Z`) } }, select: { halaqa_id: true, recorded_at: true } });
      const active = new Set(recitations.filter((r) => sameDay(r.recorded_at)).map((r) => r.teacher_membership_id));
      const rolledHalaqat = new Set(rolls.filter((r) => sameDay(r.recorded_at)).map((r) => r.halaqa_id));
      if (rolledHalaqat.size) for (const t of await tx.halaqaTeacher.findMany({ where: { halaqa_id: { in: [...rolledHalaqat] } } })) active.add(t.membership_id);

      return {
        date: d,
        items: members
          .map((m) => ({ user_id: m.user_id, name: m.user.display_name, role: m.role, status: status.get(m.id) ?? 'present', recorded_today: active.has(m.id) }))
          .sort((a, b) => a.name.localeCompare(b.name, 'ar') || a.user_id.localeCompare(b.user_id)),
      };
    });
  }

  mark(schoolId: string, adminId: string, dto: MarkDto) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      if (!validDate(dto.session_date)) throw invalid('session_date');
      const school = await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { timezone: true } });
      if (dto.session_date > localTime(new Date(), school.timezone).date) throw invalid('session_date');
      const m = await tx.membership.findFirst({ where: { user_id: dto.user_id, role: { in: [...STAFF] }, status: 'active' } });
      if (!m) throw new AppError(404, 'NOT_FOUND', 'Staff member not found');
      const existing = await tx.staffAttendanceEvent.findUnique({ where: { id: dto.id } });
      if (existing) {
        if (existing.membership_id !== m.id) throw new AppError(409, 'ID_CONFLICT', 'This id belongs to another record');
        return { id: dto.id, status: 'duplicate' };
      }
      const recordedAt = new Date(Math.min(Date.parse(dto.recorded_at), Date.now() + CLOCK_TOLERANCE_MS));
      await tx.staffAttendanceEvent.create({
        data: { id: dto.id, school_id: schoolId, membership_id: m.id, session_date: new Date(dto.session_date), status: dto.status, recorded_by: adminId, recorded_at: recordedAt },
      });
      return { id: dto.id, status: 'accepted' };
    });
  }

  mine(schoolId: string, user: AuthUser, from?: string, to?: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const school = await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { timezone: true } });
      const end = to ?? localTime(new Date(), school.timezone).date;
      const start = from ?? addDays(end, -29);
      if (!validDate(start)) throw invalid('from');
      if (!validDate(end)) throw invalid('to');
      const mine = await tx.membership.findMany({ where: { user_id: user.id, role: { in: [...STAFF] } }, select: { id: true } });
      const rows = latest(await tx.staffAttendanceEvent.findMany({ where: { membership_id: { in: mine.map((m) => m.id) }, session_date: { gte: new Date(start), lte: new Date(end) } } }));
      return {
        items: rows
          .sort((a, b) => +b.session_date - +a.session_date)
          .map((r) => ({ user_id: user.id, session_date: r.session_date.toISOString().slice(0, 10), status: r.status })),
      };
    });
  }
}
