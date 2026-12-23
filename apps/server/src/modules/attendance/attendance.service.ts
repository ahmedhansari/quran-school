import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { visibleHalaqaIds } from '../halaqat/halaqat.service.js';

export type AttendanceRow = { student_id: string; session_slot: number; status: 'present' | 'absent' | 'late' | 'excused'; recorded_at: Date };

/** Attended sessions (present or late) over counted ones; an excused session counts neither way. */
export function attendanceRate(rows: Pick<AttendanceRow, 'status'>[]): number | null {
  const counted = rows.filter((r) => r.status !== 'excused');
  return counted.length === 0 ? null : counted.filter((r) => r.status !== 'absent').length / counted.length;
}

@Injectable()
export class AttendanceService {
  constructor(private readonly prisma: PrismaService) {}

  async day(schoolId: string, user: AuthUser, halaqaId: string, date: string | undefined) {
    const parsed = new Date(`${date}T00:00:00Z`);
    if (!date || !/^\d{4}-\d{2}-\d{2}$/.test(date) || Number.isNaN(parsed.getTime()) || !parsed.toISOString().startsWith(date)) {
      throw new AppError(422, 'VALIDATION_FAILED', 'Invalid date', [{ field: 'date' }]);
    }
    return this.prisma.withSchool(schoolId, async (tx) => {
      // RLS hides other schools' halaqat; teachers and supervisors only see their own.
      const visible = await visibleHalaqaIds(tx, user, schoolId);
      const halaqa = await tx.halaqa.findFirst({ where: { id: halaqaId }, select: { id: true } });
      if (!halaqa || (visible && !visible.includes(halaqaId))) throw new AppError(404, 'NOT_FOUND', 'Halaqa not found');
      const records = await tx.$queryRaw<AttendanceRow[]>`
        SELECT student_id::text, session_slot::int, status::text, recorded_at
          FROM attendance_current
         WHERE halaqa_id = ${halaqaId}::uuid AND session_date = ${date}::date
         ORDER BY student_id, session_slot`;
      return { date, records, rate: attendanceRate(records) };
    });
  }
}
