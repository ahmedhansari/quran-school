import { randomUUID } from 'node:crypto';
import { AppError } from '../../common/errors/app-error.js';
import type { Tx } from '../../common/prisma/prisma.service.js';
import { AuthService } from '../auth/auth.service.js';
import { unusablePasswordHash } from '../auth/password.js';
import type { StudentRow, TeacherRow } from './parser.js';

const SETUP_CODE_TTL_MS = 7 * 86_400_000;

export type CommitResult = {
  saved_students: number;
  saved_teachers: number;
  skipped_existing: number;
  /** One per NEW guardian account; a guardian who already had an account gets no code and no reset. */
  setup_codes: { guardian_name: string; phone: string; code: string; students: string[] }[];
  teacher_codes: { name: string; phone: string; code: string }[];
};

/**
 * Saves already-validated rows with bulk statements inside the caller's school transaction, so any
 * failure (e.g. a halaqa that filled up since the preview) leaves nothing behind.
 */
export async function commitRows(tx: Tx, schoolId: string, adminId: string, students: StudentRow[], teachers: TeacherRow[]): Promise<CommitResult> {
  const today = new Date(new Date().toISOString().slice(0, 10));

  // --- accounts: one per distinct phone, existing ones are reused untouched
  const names = new Map<string, string>();
  for (const s of students) if (s.guardian) names.set(s.guardian.phone, names.get(s.guardian.phone) ?? s.guardian.name);
  for (const t of teachers) names.set(t.phone, names.get(t.phone) ?? t.name);
  const existing = await tx.user.findMany({ where: { phone: { in: [...names.keys()] } }, select: { id: true, phone: true } });
  const userId = new Map(existing.map((u) => [u.phone, u.id]));
  const codeOf = new Map<string, string>(); // phone -> plaintext code, new accounts only
  const fresh = [...names.keys()].filter((p) => !userId.has(p));
  if (fresh.length) {
    const password_hash = await unusablePasswordHash();
    const rows = fresh.map((phone) => ({ id: randomUUID(), phone, display_name: names.get(phone)!, password_hash }));
    await tx.user.createMany({ data: rows });
    const expires_at = new Date(Date.now() + SETUP_CODE_TTL_MS);
    await tx.setupCode.createMany({
      data: rows.map((u) => {
        const code = AuthService.newLinkCode();
        codeOf.set(u.phone, code);
        userId.set(u.phone, u.id);
        return { school_id: schoolId, user_id: u.id, code_hash: AuthService.hashCode(code), created_by: adminId, expires_at };
      }),
    });
  }

  // --- students already imported (same name under the same guardian) are skipped
  const guardianIds = [...new Set(students.filter((s) => s.guardian).map((s) => userId.get(s.guardian!.phone)!))];
  const known = new Set<string>();
  if (existing.length && guardianIds.length) {
    const links = await tx.guardianLink.findMany({ where: { guardian_user_id: { in: guardianIds } } });
    const owned = await tx.student.findMany({ where: { id: { in: links.map((l) => l.student_id) } }, select: { id: true, full_name: true } });
    const nameOf = new Map(owned.map((o) => [o.id, o.full_name]));
    for (const l of links) known.add(`${l.guardian_user_id}|${nameOf.get(l.student_id)}`);
  }
  const toSave: (StudentRow & { id: string })[] = [];
  let skipped = 0;
  for (const s of students) {
    if (s.guardian && known.has(`${userId.get(s.guardian.phone)}|${s.full_name}`)) skipped++;
    else toSave.push({ ...s, id: randomUUID() });
  }

  // --- halaqa seats: lock, recount, and refuse as a whole if anything no longer fits
  const halaqaIds = [...new Set([...toSave.map((s) => s.halaqa_id), ...teachers.map((t) => t.halaqa_id)].filter((h): h is string => !!h))];
  if (halaqaIds.length) {
    const locked = await tx.$queryRaw<{ id: string; max_students: number }[]>`SELECT id, max_students FROM halaqat WHERE id = ANY(${halaqaIds}::uuid[]) FOR UPDATE`;
    const open = await tx.enrollment.groupBy({ by: ['halaqa_id'], where: { halaqa_id: { in: halaqaIds }, to_date: null }, _count: { _all: true } });
    const used = new Map(open.map((o) => [o.halaqa_id, o._count._all]));
    for (const s of toSave) if (s.halaqa_id) used.set(s.halaqa_id, (used.get(s.halaqa_id) ?? 0) + 1);
    for (const h of locked) {
      if ((used.get(h.id) ?? 0) > h.max_students) throw new AppError(409, 'HALAQA_FULL', `A halaqa no longer has room for these students (max ${h.max_students})`);
    }
  }

  // --- students, guardians, enrolments
  if (toSave.length) {
    await tx.student.createMany({
      data: toSave.map((s) => ({
        id: s.id, global_student_id: randomUUID(), school_id: schoolId, full_name: s.full_name, gender: s.gender,
        birth_date: s.birth_date ? new Date(s.birth_date) : null,
      })),
    });
    const withGuardian = toSave.filter((s) => s.guardian);
    if (withGuardian.length) {
      await tx.membership.createMany({
        data: [...new Set(withGuardian.map((s) => userId.get(s.guardian!.phone)!))].map((user_id) => ({ user_id, school_id: schoolId, role: 'guardian' as const })),
        skipDuplicates: true,
      });
      await tx.guardianLink.createMany({
        data: withGuardian.map((s) => ({ guardian_user_id: userId.get(s.guardian!.phone)!, student_id: s.id, school_id: schoolId, relation: s.guardian!.relation })),
        skipDuplicates: true,
      });
    }
    const enrolled = toSave.filter((s) => s.halaqa_id);
    if (enrolled.length) {
      await tx.enrollment.createMany({ data: enrolled.map((s) => ({ school_id: schoolId, student_id: s.id, halaqa_id: s.halaqa_id!, from_date: today })) });
    }
  }

  // --- teachers
  if (teachers.length) {
    const teacherUsers = [...new Set(teachers.map((t) => userId.get(t.phone)!))];
    await tx.membership.createMany({ data: teacherUsers.map((user_id) => ({ user_id, school_id: schoolId, role: 'teacher' as const })), skipDuplicates: true });
    const ms = await tx.membership.findMany({ where: { school_id: schoolId, role: 'teacher', user_id: { in: teacherUsers } }, select: { id: true, user_id: true } });
    const membershipOf = new Map(ms.map((m) => [m.user_id, m.id]));
    const teaching = teachers.filter((t) => t.halaqa_id);
    if (teaching.length) {
      const primaries = await tx.halaqaTeacher.findMany({ where: { halaqa_id: { in: halaqaIds }, is_primary: true }, select: { halaqa_id: true } });
      const hasPrimary = new Set(primaries.map((p) => p.halaqa_id));
      await tx.halaqaTeacher.createMany({
        data: teaching.map((t) => {
          const primary = !hasPrimary.has(t.halaqa_id!);
          hasPrimary.add(t.halaqa_id!);
          return { halaqa_id: t.halaqa_id!, membership_id: membershipOf.get(userId.get(t.phone)!)!, school_id: schoolId, is_primary: primary };
        }),
        skipDuplicates: true,
      });
    }
  }

  // --- the one-time codes to hand out
  const byGuardian = new Map<string, string[]>();
  for (const s of toSave) if (s.guardian && codeOf.has(s.guardian.phone)) byGuardian.set(s.guardian.phone, [...(byGuardian.get(s.guardian.phone) ?? []), s.full_name]);
  return {
    saved_students: toSave.length,
    saved_teachers: teachers.length,
    skipped_existing: skipped,
    setup_codes: [...byGuardian].map(([phone, studentNames]) => ({ guardian_name: names.get(phone)!, phone, code: codeOf.get(phone)!, students: studentNames })),
    teacher_codes: teachers.filter((t) => codeOf.has(t.phone)).map((t) => ({ name: t.name, phone: t.phone, code: codeOf.get(t.phone)! })),
  };
}
