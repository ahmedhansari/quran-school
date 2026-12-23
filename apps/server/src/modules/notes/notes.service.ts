import { Inject, Injectable, Logger } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService, type Tx } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { FILE_STORE, type FileStore } from '../../common/storage/file-store.js';
import { isAdmin, visibleHalaqaIds } from '../halaqat/halaqat.service.js';
import type { TextNoteDto } from './notes.controller.js';

export const MAX_AUDIO_BYTES = 2 * 1024 * 1024;
export const MAX_AUDIO_SECONDS = 60; // FR-033a
export const AUDIO_RETENTION_DAYS = 90;
const CLOCK_TOLERANCE_MS = 5 * 60_000;
const UUIDV7_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const notFound = (what: string) => new AppError(404, 'NOT_FOUND', `${what} not found`);
const invalid = (field: string, issue: string) => new AppError(422, 'VALIDATION_FAILED', `Invalid ${field}`, [{ field, issue }]);
const EXT: Record<string, string> = { 'audio/mp4': 'm4a', 'audio/aac': 'aac', 'audio/ogg': 'ogg', 'audio/webm': 'webm', 'audio/mpeg': 'mp3', 'audio/wav': 'wav', 'audio/opus': 'opus' };

type Row = { id: string; kind: string; body: string | null; audio_seconds: number | null; audio_deleted_at: Date | null; recorded_at: Date; student_id: string };
const view = (n: Row) => ({
  id: n.id, student_id: n.student_id, kind: n.kind, body: n.body, recorded_at: n.recorded_at,
  ...(n.kind === 'audio' ? { audio_seconds: n.audio_seconds, audio_available: n.audio_deleted_at === null } : {}),
});

@Injectable()
export class NotesService {
  private readonly log = new Logger(NotesService.name);

  constructor(
    private readonly prisma: PrismaService,
    @Inject(FILE_STORE) private readonly files: FileStore,
  ) {}

  /** The halaqat whose students the caller may write about or read: all for the admin, their own for a teacher. */
  private async mayAccess(tx: Tx, user: AuthUser, schoolId: string, studentId: string, writing: boolean) {
    if (!(await tx.student.findUnique({ where: { id: studentId } }))) throw notFound('Student');
    if (isAdmin(user, schoolId)) return;
    const visible = await visibleHalaqaIds(tx, user, schoolId);
    const enrolled = await tx.enrollment.findMany({ where: { student_id: studentId, to_date: null }, select: { halaqa_id: true } });
    if (visible === null && !writing) return;
    if (!enrolled.some((e) => visible?.includes(e.halaqa_id))) throw notFound('Student');
  }

  private async author(tx: Tx, user: AuthUser, schoolId: string) {
    const m = await tx.membership.findFirst({ where: { user_id: user.id, school_id: schoolId, role: { in: ['teacher', 'school_admin'] }, status: 'active' } });
    if (!m) throw new AppError(403, 'FORBIDDEN', 'Your role does not allow this action');
    return m.id;
  }

  private at(value: string) {
    return new Date(Math.min(Date.parse(value), Date.now() + CLOCK_TOLERANCE_MS));
  }

  addText(schoolId: string, user: AuthUser, dto: TextNoteDto) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      await this.mayAccess(tx, user, schoolId, dto.student_id, true);
      const existing = await tx.teacherNote.findUnique({ where: { id: dto.id } });
      if (existing) return this.duplicate(existing, dto.student_id);
      await tx.teacherNote.create({
        data: {
          id: dto.id, school_id: schoolId, student_id: dto.student_id, recitation_event_id: dto.recitation_event_id ?? null,
          author_membership_id: await this.author(tx, user, schoolId), kind: 'text', body: dto.body, recorded_at: this.at(dto.recorded_at),
        },
      });
      return { id: dto.id, status: 'accepted' };
    });
  }

  private duplicate(existing: { id: string; student_id: string }, studentId: string) {
    if (existing.student_id !== studentId) throw new AppError(409, 'ID_CONFLICT', 'This id belongs to another record');
    return { id: existing.id, status: 'duplicate' };
  }

  async addAudio(schoolId: string, user: AuthUser, f: Record<string, string>, file: { buffer: Buffer; mimetype: string } | undefined) {
    if (!f.id || !UUIDV7_RE.test(f.id)) throw invalid('id', 'must be a UUIDv7');
    if (!f.student_id || !UUID_RE.test(f.student_id)) throw invalid('student_id', 'must be a UUID');
    const seconds = Number(f.seconds);
    if (!Number.isInteger(seconds) || seconds < 1 || seconds > MAX_AUDIO_SECONDS) throw invalid('seconds', `1 to ${MAX_AUDIO_SECONDS}`);
    if (!f.recorded_at || Number.isNaN(Date.parse(f.recorded_at))) throw invalid('recorded_at', 'must be a date and time');
    if (f.recitation_event_id && !UUIDV7_RE.test(f.recitation_event_id)) throw invalid('recitation_event_id', 'must be a UUIDv7');
    const mime = (file?.mimetype ?? '').split(';')[0]!.trim().toLowerCase();
    if (!file?.buffer?.length || !EXT[mime]) throw invalid('file', 'an audio recording is required');
    return this.prisma.withSchool(schoolId, async (tx) => {
      await this.mayAccess(tx, user, schoolId, f.student_id!, true);
      const existing = await tx.teacherNote.findUnique({ where: { id: f.id } });
      if (existing) return this.duplicate(existing, f.student_id!);
      const key = `notes/${schoolId}/${f.id}.${EXT[mime]}`;
      await this.files.put(key, file.buffer);
      try {
        await tx.teacherNote.create({
          data: {
            id: f.id!, school_id: schoolId, student_id: f.student_id!, recitation_event_id: f.recitation_event_id ?? null,
            author_membership_id: await this.author(tx, user, schoolId), kind: 'audio', audio_key: key, audio_mime: mime, audio_seconds: seconds, recorded_at: this.at(f.recorded_at!),
          },
        });
      } catch (e) {
        await this.files.delete(key); // nothing refers to the file any more
        throw e;
      }
      return { id: f.id, status: 'accepted' };
    });
  }

  list(schoolId: string, user: AuthUser, studentId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      await this.mayAccess(tx, user, schoolId, studentId, false);
      const rows = await tx.teacherNote.findMany({ where: { student_id: studentId }, orderBy: [{ recorded_at: 'desc' }, { id: 'desc' }] });
      return { items: rows.map(view) };
    });
  }

  forGuardian(schoolId: string, user: AuthUser, studentId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      if (!(await tx.guardianLink.findFirst({ where: { guardian_user_id: user.id, student_id: studentId } }))) throw notFound('Student');
      const rows = await tx.teacherNote.findMany({ where: { student_id: studentId }, orderBy: [{ recorded_at: 'desc' }, { id: 'desc' }] });
      return { items: rows.map(view) };
    });
  }

  async audio(schoolId: string, user: AuthUser, id: string) {
    const note = await this.prisma.withSchool(schoolId, async (tx) => {
      const n = await tx.teacherNote.findUnique({ where: { id } });
      if (!n || n.kind !== 'audio') throw notFound('Note');
      const guardian = await tx.guardianLink.findFirst({ where: { guardian_user_id: user.id, student_id: n.student_id } });
      if (!guardian) await this.mayAccess(tx, user, schoolId, n.student_id, false).catch(() => { throw notFound('Note'); });
      return n;
    });
    if (note.audio_deleted_at || !note.audio_key) throw new AppError(410, 'GONE', 'This recording was deleted after its retention period');
    const data = await this.files.get(note.audio_key);
    if (!data) throw new AppError(410, 'GONE', 'This recording is no longer available');
    return { data, mime: note.audio_mime ?? 'application/octet-stream' };
  }

  /** FR-033b / retention: voice files older than 90 days are deleted; the note stays as a record that it existed. */
  async purgeAudio(now = new Date()) {
    const cutoff = new Date(now.getTime() - AUDIO_RETENTION_DAYS * 86_400_000);
    const schools = await this.prisma.client.$queryRaw<{ id: string }[]>`SELECT id::text FROM job_schools()`;
    let purged = 0;
    for (const { id: schoolId } of schools) {
      await this.prisma.withSchool(schoolId, async (tx) => {
        const old = await tx.teacherNote.findMany({ where: { kind: 'audio', audio_deleted_at: null, recorded_at: { lt: cutoff } } });
        for (const n of old) {
          try {
            if (n.audio_key) await this.files.delete(n.audio_key);
            await tx.teacherNote.update({ where: { id: n.id }, data: { audio_deleted_at: now } });
            purged++;
          } catch (e) {
            this.log.error(`could not purge audio ${n.id}: ${(e as Error).message}`);
          }
        }
      });
    }
    return purged;
  }
}
