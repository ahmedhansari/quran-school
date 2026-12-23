import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { isAdmin, teachingHalaqaIds } from '../halaqat/halaqat.service.js';
import type { Tx } from '../../common/prisma/prisma.service.js';
import type { PutPlanDto } from './dto.js';

@Injectable()
export class PlansService {
  constructor(private readonly prisma: PrismaService) {}

  /** The student must be visible to the caller: RLS hides other schools, and a teacher only sees their own halaqat. */
  private async assertVisible(tx: Tx, schoolId: string, user: AuthUser, studentId: string) {
    const notFound = () => new AppError(404, 'NOT_FOUND', 'Student not found');
    if (!(await tx.student.findFirst({ where: { id: studentId }, select: { id: true } }))) throw notFound();
    if (!isAdmin(user, schoolId) && !(await this.isSupervisor(tx, user, schoolId))) {
      const mine = await teachingHalaqaIds(tx, user, schoolId);
      const enrolled = await tx.enrollment.findFirst({ where: { student_id: studentId, halaqa_id: { in: mine }, to_date: null } });
      if (!enrolled) throw notFound();
    }
  }

  private async isSupervisor(tx: Tx, user: AuthUser, schoolId: string) {
    return !!(await tx.membership.findFirst({ where: { user_id: user.id, school_id: schoolId, role: 'supervisor' }, select: { id: true } }));
  }

  async get(schoolId: string, user: AuthUser, studentId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      await this.assertVisible(tx, schoolId, user, studentId);
      const plan = await tx.memorizationPlan.findFirst({ where: { student_id: studentId } });
      if (!plan) throw new AppError(404, 'NOT_FOUND', 'Plan not found');
      return { ...plan, major_review_juz: Number(plan.major_review_juz) };
    });
  }

  async remove(schoolId: string, user: AuthUser, studentId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      await this.assertVisible(tx, schoolId, user, studentId);
      const { count } = await tx.memorizationPlan.deleteMany({ where: { student_id: studentId } });
      if (!count) throw new AppError(404, 'NOT_FOUND', 'Plan not found');
      return { deleted: true };
    });
  }

  async put(schoolId: string, user: AuthUser, studentId: string, dto: PutPlanDto) {
    const notFound = () => new AppError(404, 'NOT_FOUND', 'Student not found');
    return this.prisma.withSchool(schoolId, async (tx) => {
      // RLS hides other schools' students; a teacher also only sees their own halaqat.
      if (!(await tx.student.findFirst({ where: { id: studentId }, select: { id: true } }))) throw notFound();
      if (!isAdmin(user, schoolId)) {
        const mine = await teachingHalaqaIds(tx, user, schoolId);
        const enrolled = await tx.enrollment.findFirst({ where: { student_id: studentId, halaqa_id: { in: mine }, to_date: null } });
        if (!enrolled) throw notFound();
      }
      const school = await tx.school.findFirstOrThrow({ where: { id: schoolId }, select: { mushaf_edition_id: true } });
      const [surah] = await tx.$queryRaw<{ ayah_count: number }[]>`
        SELECT ayah_count::int FROM edition_surahs WHERE edition_id = ${school.mushaf_edition_id}::uuid AND surah = ${dto.start_surah}`;
      if (surah && dto.start_ayah > surah.ayah_count) {
        throw new AppError(422, 'VALIDATION_FAILED', 'Invalid start_ayah', [{ field: 'start_ayah' }]);
      }
      const member = await tx.membership.findFirstOrThrow({
        where: { user_id: user.id, school_id: schoolId, role: { in: ['school_admin', 'teacher'] } },
        select: { id: true },
      });
      const data = {
        direction: dto.direction,
        start_surah: dto.start_surah,
        start_ayah: dto.start_ayah,
        daily_new_ayahs: dto.daily_new_ayahs ?? null,
        daily_new_lines: dto.daily_new_lines ?? null,
        daily_new_thumns: dto.daily_new_thumns ?? null,
        minor_review_pages: dto.minor_review_pages,
        major_review_juz: dto.major_review_juz,
        major_review_thumns: dto.major_review_thumns ?? null,
        updated_at: new Date(),
        updated_by: member.id,
      };
      const saved = await tx.memorizationPlan.upsert({
        where: { student_id: studentId },
        create: { student_id: studentId, school_id: schoolId, ...data },
        update: data,
      });
      return { ...saved, major_review_juz: Number(saved.major_review_juz) };
    });
  }
}
