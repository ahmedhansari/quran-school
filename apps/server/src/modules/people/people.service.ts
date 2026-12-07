import { Injectable } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { isAdmin, teachingHalaqaIds } from '../halaqat/halaqat.service.js';
import type { CreateStudentDto, ListStudentsQuery, UpdateStudentDto } from './dto.js';

@Injectable()
export class PeopleService {
  constructor(private readonly prisma: PrismaService) {}

  /** Admin: every student. Teacher: only students currently enrolled in the teacher's own halaqat. */
  list(schoolId: string, user: AuthUser, query: ListStudentsQuery) {
    const page = query.page ?? 1;
    const pageSize = query.page_size ?? 50;
    return this.prisma.withSchool(schoolId, async (tx) => {
      let halaqat: string[] | null = isAdmin(user, schoolId) ? null : await teachingHalaqaIds(tx, user, schoolId);
      if (query.halaqa_id) halaqat = halaqat === null || halaqat.includes(query.halaqa_id) ? [query.halaqa_id] : [];
      const where: Record<string, unknown> = {};
      if (query.q) where.full_name = { contains: query.q, mode: 'insensitive' };
      if (halaqat !== null) {
        const rows = await tx.enrollment.findMany({ where: { halaqa_id: { in: halaqat }, to_date: null }, select: { student_id: true } });
        where.id = { in: [...new Set(rows.map((r) => r.student_id))] };
      }
      const [items, total] = await Promise.all([
        tx.student.findMany({ where, orderBy: [{ full_name: 'asc' }, { id: 'asc' }], skip: (page - 1) * pageSize, take: pageSize }),
        tx.student.count({ where }),
      ]);
      return { items: items.map(view), page, page_size: pageSize, total };
    });
  }

  create(schoolId: string, dto: CreateStudentDto) {
    return this.prisma.withSchool(schoolId, async (tx) =>
      view(
        await tx.student.create({
          data: {
            school_id: schoolId,
            global_student_id: randomUUID(),
            full_name: dto.full_name,
            gender: dto.gender,
            birth_date: dto.birth_date ? new Date(dto.birth_date) : null,
          },
        }),
      ),
    );
  }

  update(schoolId: string, id: string, dto: UpdateStudentDto) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      if (!(await tx.student.findUnique({ where: { id } }))) throw new AppError(404, 'NOT_FOUND', 'Student not found');
      const { birth_date, ...rest } = dto;
      return view(await tx.student.update({ where: { id }, data: { ...rest, ...(birth_date ? { birth_date: new Date(birth_date) } : {}) } }));
    });
  }
}

const view = (s: {
  id: string; full_name: string; gender: string; birth_date: Date | null; status: string; photo_consent: boolean;
}) => ({
  id: s.id,
  full_name: s.full_name,
  gender: s.gender,
  birth_date: s.birth_date ? s.birth_date.toISOString().slice(0, 10) : null,
  status: s.status,
  photo_consent: s.photo_consent,
});
