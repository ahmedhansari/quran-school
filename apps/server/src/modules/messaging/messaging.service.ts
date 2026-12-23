import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService, type Tx } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { isAdmin } from '../halaqat/halaqat.service.js';
import { localTime } from '../notifications/local-time.js';
import type { HoursDto, OpenThreadDto, SendDto } from './messaging.controller.js';

const notFound = (what = 'Thread') => new AppError(404, 'NOT_FOUND', `${what} not found`);
const hhmm = (m: number) => `${String(Math.floor(m / 60)).padStart(2, '0')}:${String(m % 60).padStart(2, '0')}`;
const minutes = (s: string) => Number(s.slice(0, 2)) * 60 + Number(s.slice(3));

type Thread = { id: string; guardian_user_id: string; student_id: string; teacher_membership_id: string | null; created_at: Date };
type Side = 'guardian' | 'teacher' | 'admin';

@Injectable()
export class MessagingService {
  constructor(private readonly prisma: PrismaService) {}

  /** Memberships of the caller as a teacher in this school. */
  private async teacherIds(tx: Tx, user: AuthUser, schoolId: string) {
    return (await tx.membership.findMany({ where: { user_id: user.id, school_id: schoolId, role: 'teacher', status: 'active' }, select: { id: true } })).map((m) => m.id);
  }

  /** Teachers of the halaqa the student is in now. A conversation with a teacher only lives while that holds. */
  private async currentTeachers(tx: Tx, studentId: string) {
    const enr = await tx.enrollment.findMany({ where: { student_id: studentId, to_date: null }, select: { halaqa_id: true } });
    return (await tx.halaqaTeacher.findMany({ where: { halaqa_id: { in: enr.map((e) => e.halaqa_id) } }, select: { membership_id: true } })).map((t) => t.membership_id);
  }

  private async isOpen(tx: Tx, t: Thread) {
    return t.teacher_membership_id === null || (await this.currentTeachers(tx, t.student_id)).includes(t.teacher_membership_id);
  }

  /** Which side of the thread the caller is on; anyone else gets 404. */
  private async side(tx: Tx, user: AuthUser, schoolId: string, t: Thread): Promise<Side> {
    if (t.guardian_user_id === user.id) return 'guardian';
    if (t.teacher_membership_id && (await this.teacherIds(tx, user, schoolId)).includes(t.teacher_membership_id)) return 'teacher';
    if (isAdmin(user, schoolId)) return 'admin';
    throw notFound();
  }

  async contacts(schoolId: string, user: AuthUser) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const ids = (await tx.guardianLink.findMany({ where: { guardian_user_id: user.id }, select: { student_id: true } })).map((l) => l.student_id);
      const students = await tx.student.findMany({ where: { id: { in: ids } }, select: { id: true, full_name: true }, orderBy: [{ full_name: 'asc' }, { id: 'asc' }] });
      const items = [];
      for (const s of students) {
        const ms = await tx.membership.findMany({ where: { id: { in: await this.currentTeachers(tx, s.id) } }, include: { user: { select: { display_name: true } } } });
        items.push({
          student_id: s.id, student_name: s.full_name, administration: true,
          teachers: ms.map((m) => ({ user_id: m.user_id, name: m.user.display_name })).sort((a, b) => a.name.localeCompare(b.name, 'ar') || a.user_id.localeCompare(b.user_id)),
        });
      }
      return { items };
    });
  }

  open(schoolId: string, user: AuthUser, dto: OpenThreadDto) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      if (!(await tx.guardianLink.findFirst({ where: { guardian_user_id: user.id, student_id: dto.student_id } }))) throw notFound('Student');
      let teacherMembership: string | null = null;
      if (dto.teacher_user_id) {
        const m = await tx.membership.findFirst({ where: { user_id: dto.teacher_user_id, school_id: schoolId, role: 'teacher', status: 'active' } });
        if (!m || !(await this.currentTeachers(tx, dto.student_id)).includes(m.id)) throw notFound('Teacher');
        teacherMembership = m.id;
      }
      // Two taps on "send" at once must not create two threads.
      await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtext(${`${user.id}:${dto.student_id}:${teacherMembership ?? 'admin'}`}))`;
      const existing = await tx.messageThread.findFirst({ where: { guardian_user_id: user.id, student_id: dto.student_id, teacher_membership_id: teacherMembership } });
      const t = existing ?? (await tx.messageThread.create({ data: { school_id: schoolId, guardian_user_id: user.id, student_id: dto.student_id, teacher_membership_id: teacherMembership } }));
      return { id: t.id, student_id: t.student_id, teacher_user_id: dto.teacher_user_id ?? null };
    });
  }

  async threads(schoolId: string, user: AuthUser) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const mine = await this.teacherIds(tx, user, schoolId);
      const rows = isAdmin(user, schoolId)
        ? await tx.messageThread.findMany({ where: { teacher_membership_id: null } })
        : await tx.messageThread.findMany({ where: { OR: [{ guardian_user_id: user.id }, ...(mine.length ? [{ teacher_membership_id: { in: mine } }] : [])] } });
      return { items: await this.describe(tx, schoolId, user, rows) };
    });
  }

  private async describe(tx: Tx, schoolId: string, user: AuthUser, rows: Thread[]) {
    const school = await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { timezone: true, messaging_hours_start: true, messaging_hours_end: true } });
    const now = localTime(new Date(), school.timezone).minutes;
    const inHours = now >= school.messaging_hours_start && now < school.messaging_hours_end;
    const names = new Map((await tx.student.findMany({ where: { id: { in: rows.map((r) => r.student_id) } }, select: { id: true, full_name: true } })).map((s) => [s.id, s.full_name]));
    const out = [];
    for (const t of rows) {
      const last = await tx.message.findFirst({ where: { thread_id: t.id }, orderBy: [{ created_at: 'desc' }, { id: 'desc' }] });
      const read = await tx.messageRead.findUnique({ where: { thread_id_user_id: { thread_id: t.id, user_id: user.id } } });
      const unread = await tx.message.count({ where: { thread_id: t.id, sender_user_id: { not: user.id }, ...(read ? { created_at: { gt: read.read_at } } : {}) } });
      const side = await this.side(tx, user, schoolId, t);
      const open = await this.isOpen(tx, t);
      out.push({
        id: t.id, student_id: t.student_id, student_name: names.get(t.student_id) ?? '', with_administration: t.teacher_membership_id === null,
        last_message: last ? { body: last.body, created_at: last.created_at } : null, unread,
        can_send: open && (side !== 'admin' || t.teacher_membership_id === null),
        // FR-052c: whether the teacher's alerts are within the hours the school set.
        teacher_available: inHours,
        // Both sides are told in advance that the school can review a conversation.
        school_can_review: true,
      });
    }
    return out.sort((a, b) => +(b.last_message?.created_at ?? 0) - +(a.last_message?.created_at ?? 0) || a.id.localeCompare(b.id));
  }

  private async thread(tx: Tx, id: string) {
    const t = await tx.messageThread.findUnique({ where: { id } });
    if (!t) throw notFound();
    return t;
  }

  private list(tx: Tx, id: string) {
    return tx.message.findMany({ where: { thread_id: id }, orderBy: [{ created_at: 'asc' }, { id: 'asc' }] }).then((rows) => ({
      items: rows.map((m) => ({ id: m.id, sender_user_id: m.sender_user_id, body: m.body, created_at: m.created_at })),
    }));
  }

  messages(schoolId: string, user: AuthUser, id: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const t = await this.thread(tx, id);
      const side = await this.side(tx, user, schoolId, t);
      // The admin reads teacher threads only through the recorded review route.
      if (side === 'admin' && t.teacher_membership_id) throw new AppError(403, 'FORBIDDEN', 'Use the review route');
      return this.list(tx, id);
    });
  }

  send(schoolId: string, user: AuthUser, id: string, dto: SendDto) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const t = await this.thread(tx, id);
      const side = await this.side(tx, user, schoolId, t);
      if (side === 'admin' && t.teacher_membership_id) throw new AppError(403, 'FORBIDDEN', 'The school reviews, but does not write into, a teacher\'s conversation');
      if (!(await this.isOpen(tx, t))) throw new AppError(409, 'THREAD_CLOSED', 'The student is no longer with this teacher');
      const existing = await tx.message.findUnique({ where: { id: dto.id } });
      if (existing) {
        if (existing.thread_id !== id) throw new AppError(409, 'ID_CONFLICT', 'This id belongs to another message');
        return { id: dto.id, status: 'duplicate' };
      }
      await tx.message.create({ data: { id: dto.id, school_id: schoolId, thread_id: id, sender_user_id: user.id, body: dto.body } });
      return { id: dto.id, status: 'accepted' };
    });
  }

  markRead(schoolId: string, user: AuthUser, id: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const t = await this.thread(tx, id);
      await this.side(tx, user, schoolId, t);
      const read_at = new Date();
      await tx.messageRead.upsert({
        where: { thread_id_user_id: { thread_id: id, user_id: user.id } },
        create: { thread_id: id, user_id: user.id, school_id: schoolId, read_at }, update: { read_at },
      });
      return { id, read_at };
    });
  }

  adminThreads(schoolId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const rows = await tx.messageThread.findMany({ orderBy: [{ created_at: 'desc' }, { id: 'desc' }] });
      return {
        items: rows.map((t) => ({ id: t.id, student_id: t.student_id, guardian_user_id: t.guardian_user_id, with_administration: t.teacher_membership_id === null, created_at: t.created_at })),
      };
    });
  }

  adminMessages(schoolId: string, id: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      await this.thread(tx, id);
      return this.list(tx, id);
    });
  }

  settings(schoolId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const s = await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { messaging_hours_start: true, messaging_hours_end: true } });
      return { hours_start: hhmm(s.messaging_hours_start), hours_end: hhmm(s.messaging_hours_end) };
    });
  }

  setSettings(schoolId: string, dto: HoursDto) {
    const [start, end] = [minutes(dto.hours_start), minutes(dto.hours_end)];
    if (start >= end) throw new AppError(422, 'VALIDATION_FAILED', 'The end must be after the start', [{ field: 'hours_end', issue: 'before_start' }]);
    return this.prisma.withSchool(schoolId, async (tx) => {
      await tx.school.update({ where: { id: schoolId }, data: { messaging_hours_start: start, messaging_hours_end: end } });
      return { hours_start: dto.hours_start, hours_end: dto.hours_end };
    });
  }
}
