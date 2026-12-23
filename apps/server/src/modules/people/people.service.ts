import { Injectable } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { AppError } from '../../common/errors/app-error.js';
import { normalizePhone } from '../../common/phone.js';
import { PrismaService, type Tx } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { AuthService } from '../auth/auth.service.js';
import { unusablePasswordHash } from '../auth/password.js';
import { visibleHalaqaIds } from '../halaqat/halaqat.service.js';
import type { CreateStaffDto, CreateStudentDto, LinkGuardianDto, ListStudentsQuery, UpdateStudentDto } from './dto.js';

@Injectable()
export class PeopleService {
  constructor(private readonly prisma: PrismaService) {}

  /** Admin: every student. Teacher/supervisor: only students currently enrolled in the halaqat they teach or are granted. */
  list(schoolId: string, user: AuthUser, query: ListStudentsQuery) {
    const page = query.page ?? 1;
    const pageSize = query.page_size ?? 50;
    return this.prisma.withSchool(schoolId, async (tx) => {
      let halaqat = await visibleHalaqaIds(tx, user, schoolId);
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
      const enrolled = await tx.enrollment.findMany({
        where: { student_id: { in: items.map((s) => s.id) }, to_date: null, ...(halaqat !== null ? { halaqa_id: { in: halaqat } } : {}) },
        select: { id: true, halaqa_id: true, student_id: true },
      });
      const withEnrollments = items.map((s) => ({
        ...view(s),
        enrollments: enrolled.filter((e) => e.student_id === s.id).map((e) => ({ id: e.id, halaqa_id: e.halaqa_id })),
      }));
      return { items: withEnrollments, page, page_size: pageSize, total };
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

  /** Teachers and supervisors of this school, with the halaqat each one teaches. */
  listStaff(schoolId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const members = await tx.membership.findMany({
        where: { school_id: schoolId, role: { in: ['teacher', 'supervisor'] }, status: 'active' },
        include: { user: { select: { display_name: true, phone: true } } },
        orderBy: [{ user: { display_name: 'asc' } }, { id: 'asc' }],
      });
      const taught = await tx.halaqaTeacher.findMany({ where: { membership_id: { in: members.map((m) => m.id) } } });
      return {
        items: members.map((m) => ({
          user_id: m.user_id,
          membership_id: m.id,
          role: m.role,
          display_name: m.user.display_name,
          phone: m.user.phone,
          halaqa_ids: taught.filter((t) => t.membership_id === m.id).map((t) => t.halaqa_id),
        })),
      };
    });
  }

  async createStaff(schoolId: string, adminId: string, dto: CreateStaffDto) {
    const phone = normalizePhone(dto.phone);
    if (!phone) throw invalidPhone('phone');
    return this.prisma.withSchool(schoolId, async (tx) => {
      const { user, setupCode } = await provisionUser(tx, schoolId, adminId, phone, dto.display_name);
      if (await tx.membership.findFirst({ where: { user_id: user.id, school_id: schoolId, role: dto.role } })) {
        throw new AppError(409, 'ALREADY_MEMBER', 'Already a member with this role');
      }
      const m = await tx.membership.create({ data: { user_id: user.id, school_id: schoolId, role: dto.role } });
      return { user_id: user.id, membership_id: m.id, role: dto.role, setup_code: setupCode };
    });
  }

  async linkGuardian(schoolId: string, adminId: string, studentId: string, dto: LinkGuardianDto) {
    const phone = normalizePhone(dto.phone);
    if (!phone) throw invalidPhone('phone');
    return this.prisma.withSchool(schoolId, async (tx) => {
      if (!(await tx.student.findUnique({ where: { id: studentId } }))) throw new AppError(404, 'NOT_FOUND', 'Student not found');
      const { user, setupCode } = await provisionUser(tx, schoolId, adminId, phone, dto.display_name);
      if (await tx.guardianLink.findUnique({ where: { guardian_user_id_student_id: { guardian_user_id: user.id, student_id: studentId } } })) {
        throw new AppError(409, 'ALREADY_LINKED', 'Guardian is already linked to this student');
      }
      await tx.membership.upsert({
        where: { user_id_school_id_role: { user_id: user.id, school_id: schoolId, role: 'guardian' } },
        create: { user_id: user.id, school_id: schoolId, role: 'guardian' },
        update: {},
      });
      await tx.guardianLink.create({ data: { guardian_user_id: user.id, student_id: studentId, school_id: schoolId, relation: dto.relation } });
      return { user_id: user.id, student_id: studentId, relation: dto.relation, setup_code: setupCode };
    });
  }

  /** Only a guardian linked to this student may grant or withdraw photo consent. */
  setPhotoConsent(schoolId: string, guardianUserId: string, studentId: string, consent: boolean) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const link = await tx.guardianLink.findUnique({
        where: { guardian_user_id_student_id: { guardian_user_id: guardianUserId, student_id: studentId } },
      });
      if (!link) throw new AppError(404, 'NOT_FOUND', 'Student not found');
      return view(await tx.student.update({ where: { id: studentId }, data: { photo_consent: consent } }));
    });
  }
}

const SETUP_CODE_TTL_DAYS = 7;

/**
 * Finds or creates the account for `phone`. A brand-new account gets an unusable random password and a
 * one-time setup code; an existing account keeps its password and gets no code (nobody can take over a
 * login by adding its phone number to a school).
 */
async function provisionUser(tx: Tx, schoolId: string, createdBy: string, phone: string, displayName: string) {
  const existing = await tx.user.findUnique({ where: { phone } });
  if (existing) return { user: existing, setupCode: null as string | null };
  const password_hash = await unusablePasswordHash();
  const user = await tx.user.create({ data: { phone, display_name: displayName, password_hash } });
  const code = AuthService.newLinkCode();
  await tx.setupCode.create({
    data: {
      school_id: schoolId,
      user_id: user.id,
      code_hash: AuthService.hashCode(code),
      created_by: createdBy,
      expires_at: new Date(Date.now() + SETUP_CODE_TTL_DAYS * 86_400_000),
    },
  });
  return { user, setupCode: code };
}
const invalidPhone = (field: string) => new AppError(422, 'VALIDATION_FAILED', 'Invalid phone number', [{ field, issue: 'invalid phone' }]);

// The photo is returned only while a guardian's consent stands (NFR-017).
const view = (s: {
  id: string; full_name: string; gender: string; birth_date: Date | null; status: string; photo_consent: boolean; photo_key: string | null;
}) => ({
  id: s.id,
  full_name: s.full_name,
  gender: s.gender,
  birth_date: s.birth_date ? s.birth_date.toISOString().slice(0, 10) : null,
  status: s.status,
  photo_consent: s.photo_consent,
  photo_key: s.photo_consent ? s.photo_key : null,
});
