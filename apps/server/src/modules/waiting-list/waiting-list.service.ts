import { Injectable } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import type { AcceptDto, CreateRequestDto } from './waiting-list.controller.js';

const STATUSES = ['waiting', 'accepted', 'rejected', 'withdrawn'];
const notFound = () => new AppError(404, 'NOT_FOUND', 'Request not found');
const today = () => new Date(new Date().toISOString().slice(0, 10));

@Injectable()
export class WaitingListService {
  constructor(private readonly prisma: PrismaService) {}

  create(schoolId: string, dto: CreateRequestDto) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      // Positions are handed out one at a time, so two requests never share a place.
      await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtext(${`waiting:${schoolId}`}))`;
      if (await tx.waitingRequest.findFirst({ where: { status: 'waiting', guardian_phone: dto.guardian_phone, student_name: dto.student_name } })) {
        throw new AppError(409, 'DUPLICATE_REQUEST', 'This child is already on the waiting list');
      }
      const last = await tx.waitingRequest.aggregate({ _max: { position: true } });
      const r = await tx.waitingRequest.create({
        data: {
          school_id: schoolId, student_name: dto.student_name, guardian_name: dto.guardian_name, guardian_phone: dto.guardian_phone, gender: dto.gender,
          birth_date: dto.birth_date ? new Date(dto.birth_date.slice(0, 10)) : null, notes: dto.notes ?? null, position: (last._max.position ?? 0) + 1,
        },
      });
      return { id: r.id, position: r.position, status: r.status };
    });
  }

  list(schoolId: string, status?: string) {
    if (status !== undefined && !STATUSES.includes(status)) throw new AppError(422, 'VALIDATION_FAILED', 'Invalid status', [{ field: 'status' }]);
    return this.prisma.withSchool(schoolId, async (tx) => {
      const waiting = await tx.waitingRequest.findMany({ where: { status: 'waiting' }, orderBy: { position: 'asc' }, select: { id: true } });
      const rank = new Map(waiting.map((w, i) => [w.id, i + 1]));
      const rows = await tx.waitingRequest.findMany({ where: status ? { status } : {}, orderBy: { position: 'asc' } });
      return {
        items: rows.map((r) => ({
          id: r.id, student_name: r.student_name, guardian_name: r.guardian_name, guardian_phone: r.guardian_phone, gender: r.gender,
          birth_date: r.birth_date, notes: r.notes, status: r.status, position: r.position, rank: rank.get(r.id) ?? null,
          student_id: r.student_id, decision_note: r.decision_note, created_at: r.created_at, decided_at: r.decided_at,
        })),
      };
    });
  }

  private async waiting(tx: Parameters<Parameters<PrismaService['withSchool']>[1]>[0], id: string) {
    const r = await tx.waitingRequest.findUnique({ where: { id } });
    if (!r) throw notFound();
    if (r.status !== 'waiting') throw new AppError(409, 'ALREADY_DECIDED', `This request is already ${r.status}`);
    return r;
  }

  /** Registers the child from the request's own data. If a halaqa is named and full, nothing at all is changed. */
  accept(schoolId: string, id: string, dto: AcceptDto) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const r = await this.waiting(tx, id);
      if (dto.halaqa_id) {
        // Row lock: two acceptances cannot both take the last seat.
        const [h] = await tx.$queryRaw<{ max_students: number }[]>`SELECT max_students FROM halaqat WHERE id = ${dto.halaqa_id}::uuid FOR UPDATE`;
        if (!h) throw new AppError(404, 'NOT_FOUND', 'Halaqa not found');
        if ((await tx.enrollment.count({ where: { halaqa_id: dto.halaqa_id, to_date: null } })) >= h.max_students) {
          throw new AppError(409, 'HALAQA_FULL', `Halaqa is full (${h.max_students} students)`);
        }
      }
      const student = await tx.student.create({
        data: { global_student_id: randomUUID(), school_id: schoolId, full_name: r.student_name, gender: r.gender, birth_date: r.birth_date },
      });
      if (dto.halaqa_id) await tx.enrollment.create({ data: { school_id: schoolId, student_id: student.id, halaqa_id: dto.halaqa_id, from_date: today() } });
      await tx.waitingRequest.update({ where: { id }, data: { status: 'accepted', student_id: student.id, decided_at: new Date() } });
      return { id, status: 'accepted', student_id: student.id };
    });
  }

  close(schoolId: string, id: string, status: 'rejected' | 'withdrawn', reason?: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      await this.waiting(tx, id);
      await tx.waitingRequest.update({ where: { id }, data: { status, decision_note: reason ?? null, decided_at: new Date() } });
      return { id, status };
    });
  }
}
