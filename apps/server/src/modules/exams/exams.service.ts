import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService, type Tx } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { isAdmin } from '../halaqat/halaqat.service.js';
import type { AssignDto, ResultDto, SettingsDto } from './dto.js';

const PAGES_PER_JUZ = 20;
const GAP_SAMPLE = 10; // the last reviews that count towards the teacher's average
const CLOCK_TOLERANCE_MS = 5 * 60_000;
const notFound = (what: string) => new AppError(404, 'NOT_FOUND', `${what} not found`);
const forbidden = () => new AppError(403, 'FORBIDDEN', 'Your role does not allow this action');
const invalid = (field: string, issue: string) => new AppError(422, 'VALIDATION_FAILED', `Invalid ${field}`, [{ field, issue }]);

type Result = {
  id: string; student_id: string; corrects_result_id: string | null; from_surah: number; from_ayah: number; to_surah: number; to_ayah: number;
  score: number; outcome: string; note: string | null; recorded_at: Date; examiner_membership_id: string;
};

/** Results nobody has corrected since. A correction replaces its target and may itself be corrected. */
const withSuperseded = (rows: Result[]) => {
  const by = new Map<string, string>();
  for (const r of rows) if (r.corrects_result_id) by.set(r.corrects_result_id, r.id);
  return rows.map((r) => ({ ...r, superseded_by: by.get(r.id) ?? null }));
};

@Injectable()
export class ExamsService {
  constructor(private readonly prisma: PrismaService) {}

  settings(schoolId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const s = await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { exam_unit_juz: true, exam_pass_mark: true } });
      return { unit_juz: s.exam_unit_juz, pass_mark: s.exam_pass_mark };
    });
  }

  setSettings(schoolId: string, dto: SettingsDto) {
    // FR-060a: one juz, or five.
    if (dto.unit_juz !== 1 && dto.unit_juz !== 5) throw invalid('unit_juz', 'must be 1 or 5');
    return this.prisma.withSchool(schoolId, async (tx) => {
      await tx.school.update({ where: { id: schoolId }, data: { exam_unit_juz: dto.unit_juz, exam_pass_mark: dto.pass_mark } });
      return { unit_juz: dto.unit_juz, pass_mark: dto.pass_mark };
    });
  }

  /** Teachers (primary or not) of the student's current halaqa. */
  private async teachersOf(tx: Tx, studentId: string): Promise<Set<string>> {
    const enr = await tx.enrollment.findMany({ where: { student_id: studentId, to_date: null }, select: { halaqa_id: true } });
    const rows = await tx.halaqaTeacher.findMany({ where: { halaqa_id: { in: enr.map((e) => e.halaqa_id) } }, select: { membership_id: true } });
    return new Set(rows.map((r) => r.membership_id));
  }

  assign(schoolId: string, adminId: string, dto: AssignDto) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      if (!(await tx.student.findUnique({ where: { id: dto.student_id } }))) throw notFound('Student');
      const m = await tx.membership.findFirst({
        where: { user_id: dto.examiner_user_id, school_id: schoolId, role: { in: ['teacher', 'supervisor'] }, status: 'active' },
      });
      if (!m) throw notFound('Examiner');
      // FR-060b: the examiner never teaches the student.
      if ((await this.teachersOf(tx, dto.student_id)).has(m.id)) throw new AppError(422, 'EXAMINER_TEACHES_STUDENT', 'The examiner teaches this student');
      const { exam_unit_juz } = await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { exam_unit_juz: true } });
      const a = await tx.examAssignment.create({
        data: {
          school_id: schoolId, student_id: dto.student_id, examiner_membership_id: m.id, unit_juz: exam_unit_juz, created_by: adminId,
          scheduled_for: dto.scheduled_for ? new Date(dto.scheduled_for.slice(0, 10)) : null,
        },
      });
      return { id: a.id, student_id: a.student_id, examiner_user_id: dto.examiner_user_id, unit_juz: a.unit_juz, status: a.status };
    });
  }

  assignments(schoolId: string, user: AuthUser) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const mine = isAdmin(user, schoolId) ? null : await tx.membership.findMany({ where: { user_id: user.id, school_id: schoolId }, select: { id: true } });
      const rows = await tx.examAssignment.findMany({
        where: { status: 'assigned', ...(mine ? { examiner_membership_id: { in: mine.map((m) => m.id) } } : {}) },
        orderBy: [{ created_at: 'asc' }, { id: 'asc' }],
      });
      const names = new Map((await tx.student.findMany({ select: { id: true, full_name: true } })).map((x) => [x.id, x.full_name]));
      return { items: rows.map((a) => ({ id: a.id, student_id: a.student_id, student_name: names.get(a.student_id) ?? '', unit_juz: a.unit_juz, scheduled_for: a.scheduled_for, status: a.status })) };
    });
  }

  /** An assignment is withdrawn by status, never deleted. */
  cancel(schoolId: string, id: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const a = await tx.examAssignment.findUnique({ where: { id } });
      if (!a) throw notFound('Assignment');
      await tx.examAssignment.update({ where: { id }, data: { status: 'cancelled' } });
      return { id, status: 'cancelled' };
    });
  }

  async record(schoolId: string, user: AuthUser, dto: ResultDto) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      if (!(await tx.student.findUnique({ where: { id: dto.student_id } }))) throw notFound('Student');
      const mine = await tx.membership.findMany({ where: { user_id: user.id, school_id: schoolId, status: 'active' }, select: { id: true } });
      const mineIds = new Set(mine.map((m) => m.id));
      const teachers = await this.teachersOf(tx, dto.student_id);
      if ([...mineIds].some((id) => teachers.has(id))) throw forbidden(); // FR-060b, checked again at the time of the exam
      const assignment = await tx.examAssignment.findFirst({
        where: { student_id: dto.student_id, status: 'assigned', examiner_membership_id: { in: [...mineIds] } },
      });
      if (!assignment) throw forbidden();

      const existing = await tx.examResult.findUnique({ where: { id: dto.id } });
      if (existing) {
        if (existing.student_id !== dto.student_id) throw new AppError(409, 'ID_CONFLICT', 'This id belongs to another record');
        return { id: existing.id, status: 'duplicate', outcome: existing.outcome };
      }

      const surahs = new Map((await tx.editionSurah.findMany({ where: { edition_id: (await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { mushaf_edition_id: true } })).mushaf_edition_id } })).map((s) => [s.surah, s.ayah_count]));
      for (const [f, s, a] of [['from', dto.from_surah, dto.from_ayah], ['to', dto.to_surah, dto.to_ayah]] as const) {
        const count = surahs.get(s);
        if (count === undefined || a > count) throw invalid(`${f}_ayah`, 'outside the surah');
      }
      if (dto.from_surah > dto.to_surah || (dto.from_surah === dto.to_surah && dto.from_ayah > dto.to_ayah)) throw invalid('to_surah', 'range is reversed');

      if (dto.corrects_result_id) {
        const target = await tx.examResult.findUnique({ where: { id: dto.corrects_result_id } });
        if (!target || target.student_id !== dto.student_id) throw invalid('corrects_result_id', 'unknown result');
      }
      const at = Date.parse(dto.recorded_at);
      const recordedAt = new Date(Math.min(at, Date.now() + CLOCK_TOLERANCE_MS));
      const { exam_pass_mark } = await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { exam_pass_mark: true } });
      const outcome = dto.score >= exam_pass_mark ? 'pass' : 'retry';
      await tx.examResult.create({
        data: {
          id: dto.id, school_id: schoolId, student_id: dto.student_id, assignment_id: assignment.id, examiner_membership_id: assignment.examiner_membership_id,
          corrects_result_id: dto.corrects_result_id ?? null, from_surah: dto.from_surah, from_ayah: dto.from_ayah, to_surah: dto.to_surah, to_ayah: dto.to_ayah,
          score: dto.score, outcome, note: dto.note ?? null, recorded_at: recordedAt, device_id: dto.device_id, app_version: dto.app_version,
        },
      });
      return { id: dto.id, status: 'accepted', outcome };
    });
  }

  results(schoolId: string, user: AuthUser, studentId?: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const admin = isAdmin(user, schoolId);
      const mine = admin ? null : (await tx.membership.findMany({ where: { user_id: user.id, school_id: schoolId }, select: { id: true } })).map((m) => m.id);
      const rows = await tx.examResult.findMany({
        where: { ...(studentId ? { student_id: studentId } : {}), ...(mine ? { examiner_membership_id: { in: mine } } : {}) },
        orderBy: [{ recorded_at: 'asc' }, { id: 'asc' }],
      });
      return { items: withSuperseded(rows).map((r) => ({ ...this.view(r), superseded_by: r.superseded_by })) };
    });
  }

  private view(r: Result) {
    return {
      id: r.id, student_id: r.student_id, from: [r.from_surah, r.from_ayah], to: [r.to_surah, r.to_ayah], score: r.score, outcome: r.outcome,
      note: r.note, recorded_at: r.recorded_at, corrects_result_id: r.corrects_result_id,
    };
  }

  /** Students with solid memorisation worth at least one more unit than they have passed (scenario 1). */
  ready(schoolId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const { exam_unit_juz: unit } = await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { exam_unit_juz: true } });
      const progress = await tx.studentProgress.findMany({ where: { solid_pages: { gte: PAGES_PER_JUZ * unit } } });
      const results = withSuperseded(await tx.examResult.findMany({ where: { student_id: { in: progress.map((p) => p.student_id) } } }));
      const passes = new Map<string, number>();
      for (const r of results) if (r.outcome === 'pass' && !r.superseded_by) passes.set(r.student_id, (passes.get(r.student_id) ?? 0) + 1);
      const students = new Map((await tx.student.findMany({ where: { id: { in: progress.map((p) => p.student_id) }, status: 'active' }, select: { id: true, full_name: true } })).map((s) => [s.id, s.full_name]));
      const items = progress
        .map((p) => ({
          student_id: p.student_id, full_name: students.get(p.student_id) ?? '', unit_juz: unit,
          solid_pages: Number(p.solid_pages), units_ready: Math.floor(Number(p.solid_pages) / (PAGES_PER_JUZ * unit)) - (passes.get(p.student_id) ?? 0),
        }))
        .filter((x) => x.units_ready > 0 && students.has(x.student_id))
        .sort((a, b) => a.full_name.localeCompare(b.full_name, 'ar') || a.student_id.localeCompare(b.student_id));
      return { items };
    });
  }

  /** FR-061a: average of the teachers' latest review grades inside the exam range (out of 100) minus the committee score. */
  gap(schoolId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const results = withSuperseded(await tx.examResult.findMany({ orderBy: [{ recorded_at: 'asc' }, { id: 'asc' }] })).filter((r) => !r.superseded_by);
      const names = new Map((await tx.student.findMany({ select: { id: true, full_name: true } })).map((x) => [x.id, x.full_name]));
      const items = [];
      for (const r of results) {
        const reviews = await tx.recitationEvent.findMany({
          where: { student_id: r.student_id, type: { in: ['minor_review', 'major_review'] } },
          orderBy: [{ recorded_at: 'desc' }, { id: 'desc' }],
        });
        const after = (s: number, a: number, s0: number, a0: number) => s > s0 || (s === s0 && a >= a0);
        const inRange = reviews.filter((e) => after(e.from_surah, e.from_ayah, r.from_surah, r.from_ayah) && after(r.to_surah, r.to_ayah, e.to_surah, e.to_ayah)).slice(0, GAP_SAMPLE);
        const avg = inRange.length ? (inRange.reduce((n, e) => n + e.grade, 0) / inRange.length) * 20 : null;
        items.push({ result_id: r.id, student_id: r.student_id, student_name: names.get(r.student_id) ?? '', committee_score: r.score, teacher_average: avg, gap: avg === null ? null : avg - r.score, sample: inRange.length });
      }
      return { items };
    });
  }

  /** What a guardian may see: the outcome of the child's exams, never the comparison with the teacher's grades. */
  forGuardian(schoolId: string, user: AuthUser, studentId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      if (!(await tx.guardianLink.findFirst({ where: { guardian_user_id: user.id, student_id: studentId } }))) throw notFound('Student');
      const rows = withSuperseded(await tx.examResult.findMany({ where: { student_id: studentId }, orderBy: [{ recorded_at: 'desc' }, { id: 'desc' }] })).filter((r) => !r.superseded_by);
      return { items: rows.map((r) => ({ id: r.id, from: [r.from_surah, r.from_ayah], to: [r.to_surah, r.to_ayah], score: r.score, outcome: r.outcome, recorded_at: r.recorded_at })) };
    });
  }
}
