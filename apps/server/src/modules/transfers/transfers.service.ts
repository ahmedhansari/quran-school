import { Injectable } from '@nestjs/common';
import { createHash, randomInt } from 'node:crypto';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService, type Tx } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { computeProgress, memorisedRanges, pagesOf, type Range4 } from '../progress/progress.js';
import { ProgressService } from '../progress/progress.service.js';

const OFFER_DAYS = 7;
const ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no look-alike characters
const hash = (code: string) => createHash('sha256').update(`transfer:${code.toUpperCase()}`).digest('hex');
const notFound = (what = 'Transfer') => new AppError(404, 'NOT_FOUND', `${what} not found`);
const forbidden = () => new AppError(403, 'FORBIDDEN', 'This step belongs to the other school');
const conflict = (code: string, message: string) => new AppError(409, code, message);

/** Everything the receiving school may know. Deliberately no grades, notes, messages or teachers (FR-014b). */
type Snapshot = {
  global_student_id: string; full_name: string; gender: 'm' | 'f'; birth_date: string | null;
  memorised: Range4[]; solid: Range4[]; last_new: [number, number] | null; source_pages: { memorised: number; solid: number };
};

@Injectable()
export class TransfersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly progress: ProgressService,
  ) {}

  /** A guardian's one-time code. Making a new one withdraws the earlier offer for the same child. */
  offer(schoolId: string, user: AuthUser, studentId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      if (!(await tx.guardianLink.findFirst({ where: { guardian_user_id: user.id, student_id: studentId } }))) throw notFound('Student');
      const student = await tx.student.findUniqueOrThrow({ where: { id: studentId } });
      if (student.status !== 'active') throw conflict('STUDENT_NOT_ACTIVE', 'Only an active student can be moved');
      await tx.transferRequest.updateMany({ where: { from_student_id: studentId, status: 'offered' }, data: { status: 'cancelled' } });
      const code = Array.from({ length: 10 }, () => ALPHABET[randomInt(ALPHABET.length)]).join('');
      const now = new Date();
      const expires = new Date(now.getTime() + OFFER_DAYS * 86_400_000);
      await tx.transferRequest.create({
        data: { from_school_id: schoolId, from_student_id: studentId, guardian_user_id: user.id, code_hash: hash(code), guardian_consent_at: now, expires_at: expires },
      });
      return { code, expires_at: expires };
    });
  }

  withdraw(schoolId: string, user: AuthUser, id: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const r = await tx.transferRequest.findFirst({ where: { id, from_school_id: schoolId, guardian_user_id: user.id, status: 'offered' } });
      if (!r) throw notFound('Offer');
      await tx.transferRequest.update({ where: { id }, data: { status: 'cancelled' } });
      return { id, status: 'cancelled' };
    });
  }

  redeem(schoolId: string, code: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const [row] = await tx.$queryRaw<{ id: string }[]>`SELECT id FROM transfer_claim(${hash(code)})`;
      if (!row) throw notFound('Code'); // unknown, used, expired and own-school codes all look the same
      return { id: row.id, status: 'claimed' };
    });
  }

  list(schoolId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const rows = await tx.transferRequest.findMany({ where: { status: { not: 'cancelled' }, NOT: { status: 'offered' } }, orderBy: [{ created_at: 'desc' }, { id: 'desc' }] });
      const items = [];
      for (const r of rows) {
        const outgoing = r.from_school_id === schoolId;
        const name = outgoing ? (await tx.student.findUnique({ where: { id: r.from_student_id }, select: { full_name: true } }))?.full_name : undefined;
        items.push({
          id: r.id, status: r.status, direction: outgoing ? 'outgoing' : 'incoming', created_at: r.created_at,
          ...(outgoing ? { student_name: name } : {}),
        });
      }
      return { items };
    });
  }

  private async mine(tx: Tx, id: string) {
    const r = await tx.transferRequest.findUnique({ where: { id } });
    if (!r) throw notFound(); // not either school's row: the other school's business is invisible
    return r;
  }

  approve(schoolId: string, id: string) {
    return this.prisma.withSchool(
      schoolId,
      async (tx) => {
        const r = await this.mine(tx, id);
        if (r.from_school_id !== schoolId) throw forbidden();
        if (r.status !== 'claimed') throw conflict('INVALID_STATE', `This transfer is ${r.status}`);
        const student = await tx.student.findUniqueOrThrow({ where: { id: r.from_student_id } });
        const events = (await this.progress.eventsOf(tx, [student.id])).get(student.id)!;
        const ayahs = await this.progress.ayahsOf(tx, schoolId);
        const ranges = memorisedRanges(ayahs, events.recitations);
        const p = computeProgress(ayahs, events.recitations, events.attendance);
        const snapshot: Snapshot = {
          global_student_id: student.global_student_id, full_name: student.full_name, gender: student.gender,
          birth_date: student.birth_date ? student.birth_date.toISOString().slice(0, 10) : null,
          memorised: ranges.memorised, solid: ranges.solid, last_new: p.last_new, source_pages: { memorised: p.total_pages, solid: p.solid_pages },
        };
        await tx.transferRequest.update({ where: { id }, data: { status: 'ready', from_admin_approved_at: new Date(), snapshot: snapshot as never } });
        return { id, status: 'ready' };
      },
      { timeout: 30_000 },
    );
  }

  complete(schoolId: string, id: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const r = await this.mine(tx, id);
      if (r.to_school_id !== schoolId) throw forbidden();
      if (r.status !== 'ready' || !r.snapshot) throw conflict('INVALID_STATE', r.status === 'claimed' ? 'The school of origin has not approved yet' : `This transfer is ${r.status}`);
      const s = r.snapshot as unknown as Snapshot;
      const student = await tx.student.create({
        data: { global_student_id: s.global_student_id, school_id: schoolId, full_name: s.full_name, gender: s.gender, birth_date: s.birth_date ? new Date(s.birth_date) : null },
      });
      const [released] = await tx.$queryRaw<{ ok: boolean }[]>`SELECT transfer_release_source(${id}::uuid) AS ok`;
      if (!released?.ok) throw conflict('INVALID_STATE', 'The transfer can no longer be completed');
      await tx.transferRequest.update({ where: { id }, data: { status: 'completed', to_student_id: student.id, completed_at: new Date() } });
      return { id, status: 'completed', student_id: student.id };
    });
  }

  summary(schoolId: string, id: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const r = await this.mine(tx, id);
      if (r.to_school_id !== schoolId) throw forbidden();
      if (!['ready', 'completed'].includes(r.status) || !r.snapshot) throw conflict('INVALID_STATE', 'There is no summary yet');
      const s = r.snapshot as unknown as Snapshot;
      // Pages follow the receiving school's own edition, from the same surah:ayah ranges.
      const ayahs = await this.progress.ayahsOf(tx, schoolId);
      return {
        memorised: s.memorised, solid: s.solid, last_new: s.last_new, source_pages: s.source_pages,
        pages: { memorised: pagesOf(ayahs, s.memorised), solid: pagesOf(ayahs, s.solid) },
      };
    });
  }
}

