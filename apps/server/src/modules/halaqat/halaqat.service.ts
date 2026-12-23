import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService, type Tx } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { supervisedHalaqaIds } from '../access-grants/access-grants.service.js';
import type { AddTeacherDto, CreateHalaqaDto, CreateSectionDto, UpdateHalaqaDto } from './dto.js';

const forbidden = () => new AppError(403, 'FORBIDDEN', 'Your role does not allow this action');
const today = () => new Date(new Date().toISOString().slice(0, 10));

export const isAdmin = (user: AuthUser, schoolId: string) =>
  user.isPlatformAdmin || user.memberships.some((m) => m.school_id === schoolId && m.role === 'school_admin');

/** Halaqat the caller teaches in this school (active teacher membership). */
export async function teachingHalaqaIds(tx: Tx, user: AuthUser, schoolId: string, primaryOnly = false): Promise<string[]> {
  const m = await tx.membership.findFirst({ where: { user_id: user.id, school_id: schoolId, role: 'teacher', status: 'active' } });
  if (!m) return [];
  const rows = await tx.halaqaTeacher.findMany({ where: { membership_id: m.id, ...(primaryOnly ? { is_primary: true } : {}) } });
  return rows.map((r) => r.halaqa_id);
}

/**
 * Halaqat the caller may read: `null` = all (admin, or a school-wide supervisor); otherwise the union of
 * the halaqat they teach and those a supervisor grant covers.
 */
export async function visibleHalaqaIds(tx: Tx, user: AuthUser, schoolId: string): Promise<string[] | null> {
  if (isAdmin(user, schoolId)) return null;
  const supervised = await supervisedHalaqaIds(tx, user.id, schoolId);
  if (supervised === null) return null;
  return [...new Set([...(await teachingHalaqaIds(tx, user, schoolId)), ...supervised])];
}

@Injectable()
export class HalaqatService {
  constructor(private readonly prisma: PrismaService) {}

  listSections(schoolId: string) {
    return this.prisma.withSchool(schoolId, (tx) => tx.section.findMany({ orderBy: [{ name: 'asc' }, { id: 'asc' }] }));
  }
  createSection(schoolId: string, dto: CreateSectionDto) {
    return this.prisma.withSchool(schoolId, (tx) =>
      tx.section.create({ data: { school_id: schoolId, name: dto.name, gender: dto.gender, location: dto.location ?? null } }),
    );
  }

  list(schoolId: string, user: AuthUser) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const visible = await visibleHalaqaIds(tx, user, schoolId);
      const where = visible === null ? {} : { id: { in: visible } };
      return tx.halaqa.findMany({ where, orderBy: [{ name: 'asc' }, { id: 'asc' }] });
    });
  }

  create(schoolId: string, dto: CreateHalaqaDto) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      await this.assertSection(tx, dto.section_id);
      return tx.halaqa.create({
        data: { school_id: schoolId, name: dto.name, section_id: dto.section_id ?? null, level: dto.level ?? null, max_students: dto.max_students ?? 20 },
      });
    });
  }

  update(schoolId: string, id: string, dto: UpdateHalaqaDto) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      await this.mustFind(tx, id);
      await this.assertSection(tx, dto.section_id);
      const { schedule, ...rest } = dto;
      const sessions = schedule?.map((s) => ({ day: s.day, slot: s.slot, start_time: s.start_time }));
      return tx.halaqa.update({ where: { id }, data: { ...rest, ...(sessions ? { schedule: sessions } : {}) } });
    });
  }

  addTeacher(schoolId: string, id: string, dto: AddTeacherDto) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      await this.mustFind(tx, id);
      const m = await tx.membership.findFirst({ where: { user_id: dto.user_id, school_id: schoolId, role: 'teacher', status: 'active' } });
      if (!m) throw new AppError(404, 'NOT_FOUND', 'Teacher not found');
      if (dto.is_primary) await tx.halaqaTeacher.updateMany({ where: { halaqa_id: id }, data: { is_primary: false } });
      return tx.halaqaTeacher.upsert({
        where: { halaqa_id_membership_id: { halaqa_id: id, membership_id: m.id } },
        create: { halaqa_id: id, membership_id: m.id, school_id: schoolId, is_primary: dto.is_primary ?? false },
        update: { is_primary: dto.is_primary ?? false },
      });
    });
  }

  /** Enrol a student. Admins always; a teacher only in a halaqa where they are the primary teacher. */
  enroll(schoolId: string, user: AuthUser, halaqaId: string, studentId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      // Row lock: two simultaneous enrolments cannot both take the last seat.
      const [h] = await tx.$queryRaw<{ max_students: number }[]>`SELECT max_students FROM halaqat WHERE id = ${halaqaId}::uuid FOR UPDATE`;
      if (!h) throw new AppError(404, 'NOT_FOUND', 'Halaqa not found');
      await this.assertCanManage(tx, user, schoolId, halaqaId);
      const student = await tx.student.findUnique({ where: { id: studentId } });
      if (!student) throw new AppError(404, 'NOT_FOUND', 'Student not found');
      if (await tx.enrollment.findFirst({ where: { halaqa_id: halaqaId, student_id: studentId, to_date: null } })) {
        throw new AppError(409, 'ALREADY_ENROLLED', 'Student is already in this halaqa');
      }
      const seats = await tx.enrollment.count({ where: { halaqa_id: halaqaId, to_date: null } });
      if (seats >= h.max_students) throw new AppError(409, 'HALAQA_FULL', `Halaqa is full (${h.max_students} students)`);
      return tx.enrollment.create({ data: { school_id: schoolId, student_id: studentId, halaqa_id: halaqaId, from_date: today() } });
    });
  }

  /** Ends (never deletes) an enrolment, so history stays. */
  endEnrollment(schoolId: string, user: AuthUser, id: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const e = await tx.enrollment.findUnique({ where: { id } });
      if (!e) throw new AppError(404, 'NOT_FOUND', 'Enrollment not found');
      await this.assertCanManage(tx, user, schoolId, e.halaqa_id);
      if (e.to_date) throw new AppError(409, 'ALREADY_ENDED', 'Enrollment already ended');
      return tx.enrollment.update({ where: { id }, data: { to_date: today() } });
    });
  }

  private async assertCanManage(tx: Tx, user: AuthUser, schoolId: string, halaqaId: string) {
    if (isAdmin(user, schoolId)) return;
    if (!(await teachingHalaqaIds(tx, user, schoolId, true)).includes(halaqaId)) throw forbidden();
  }
  private async mustFind(tx: Tx, id: string) {
    if (!(await tx.halaqa.findUnique({ where: { id } }))) throw new AppError(404, 'NOT_FOUND', 'Halaqa not found');
  }
  private async assertSection(tx: Tx, sectionId?: string) {
    if (sectionId && !(await tx.section.findUnique({ where: { id: sectionId } }))) throw new AppError(404, 'NOT_FOUND', 'Section not found');
  }
}
