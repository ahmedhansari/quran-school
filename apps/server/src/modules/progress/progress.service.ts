import { Injectable } from '@nestjs/common';
import { PrismaService, type Tx } from '../../common/prisma/prisma.service.js';
import type { RangeEvent } from './next-range.js';
import { computeProgress, type ProgressAttendance, type ProgressAyah } from './progress.js';

export type StudentEvents = { recitations: RangeEvent[]; attendance: ProgressAttendance[] };

@Injectable()
export class ProgressService {
  /** Mushaf page tables are reference data: they never change for an edition. */
  private readonly pages = new Map<string, ProgressAyah[]>();

  constructor(private readonly prisma: PrismaService) {}

  async ayahsOf(tx: Tx, schoolId: string): Promise<ProgressAyah[]> {
    const { mushaf_edition_id: id } = await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { mushaf_edition_id: true } });
    let rows = this.pages.get(id);
    if (!rows) {
      rows = await tx.ayahPage.findMany({
        where: { edition_id: id },
        select: { surah: true, ayah: true, page: true },
        orderBy: [{ surah: 'asc' }, { ayah: 'asc' }],
      });
      if (rows.length) this.pages.set(id, rows);
    }
    return rows;
  }

  /** All events of each student, ready for `computeProgress`. Attendance keeps the standing status only. */
  async eventsOf(tx: Tx, studentIds: string[]): Promise<Map<string, StudentEvents>> {
    const out = new Map<string, StudentEvents>(studentIds.map((id) => [id, { recitations: [], attendance: [] }]));
    for (const e of await tx.recitationEvent.findMany({ where: { student_id: { in: studentIds } } })) {
      out.get(e.student_id)!.recitations.push({
        id: e.id,
        type: e.type,
        from: [e.from_surah, e.from_ayah],
        to: [e.to_surah, e.to_ayah],
        grade: e.grade,
        recorded_at: e.recorded_at.toISOString(),
        corrects_event_id: e.corrects_event_id,
      });
    }
    const attendance = await tx.$queryRaw<(ProgressAttendance & { student_id: string })[]>`
      SELECT student_id::text, to_char(session_date, 'YYYY-MM-DD') AS date, session_slot::int AS slot, status::text
        FROM attendance_current WHERE student_id = ANY(${studentIds}::uuid[])`;
    for (const a of attendance) out.get(a.student_id)!.attendance.push({ date: a.date, slot: a.slot, status: a.status });
    return out;
  }

  /** Rewrites `student_progress` for these students (T224). Safe to repeat: it is derived from events only. */
  async recompute(schoolId: string, studentIds: string[]) {
    if (!studentIds.length) return;
    await this.prisma.withSchool(
      schoolId,
      async (tx) => {
        const ayahs = await this.ayahsOf(tx, schoolId);
        for (const [studentId, events] of await this.eventsOf(tx, studentIds)) {
          const p = computeProgress(ayahs, events.recitations, events.attendance);
          const data = {
            last_new_surah: p.last_new?.[0] ?? null,
            last_new_ayah: p.last_new?.[1] ?? null,
            total_pages_memorized: p.total_pages,
            solid_pages: p.solid_pages,
            last_recitation_at: events.recitations.map((e) => new Date(e.recorded_at)).sort((a, b) => b.getTime() - a.getTime())[0] ?? null,
            struggling_reason: p.struggling_reason,
            computed_at: new Date(),
          };
          await tx.studentProgress.upsert({
            where: { student_id: studentId },
            create: { student_id: studentId, school_id: schoolId, ...data },
            update: data,
          });
        }
      },
      { timeout: 60_000 },
    );
  }
}
