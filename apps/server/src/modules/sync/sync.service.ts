import { Injectable, Logger } from '@nestjs/common';
import semver from 'semver';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { isAdmin, teachingHalaqaIds } from '../halaqat/halaqat.service.js';
import { SchoolsService } from '../schools/schools.service.js';
import { localTime } from '../notifications/local-time.js';
import { NotificationsService } from '../notifications/notifications.service.js';
import { ProgressService } from '../progress/progress.service.js';

export const MAX_BATCH = 500;
const CLOCK_TOLERANCE_MS = 5 * 60_000;
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const UUIDV7_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const ISO_RE = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d+)?)?(Z|[+-]\d{2}:\d{2})$/;
const DATE_RE = /^(\d{4})-(\d{2})-(\d{2})$/;
const TYPES = ['new', 'minor_review', 'major_review', 'correction'] as const;
const STATUSES = ['present', 'absent', 'late', 'excused'] as const;
const TAGS = ['hifz', 'tajweed', 'tashkeel', 'hesitation'];

export type EventResult = { index: number; id: string | null; status: 'accepted' | 'duplicate' | 'rejected'; error?: string; field?: string; warning?: string };

class Reject extends Error {
  constructor(readonly code: string, readonly field?: string) {
    super(code);
  }
}
const bad = (field: string) => new Reject('INVALID_FIELD', field);

type Rec = {
  kind: 'recitation'; index: number; id: string; student_id: string; halaqa_id: string; type: (typeof TYPES)[number];
  corrects_event_id: string | null; session_slot: number | null; from: [number, number]; to: [number, number];
  grade: number; error_tags: string[]; note: string | null; recorded_at: Date; warning?: string;
};
type Att = {
  kind: 'attendance'; index: number; id: string; student_id: string; halaqa_id: string; session_date: Date; session_slot: number;
  status: (typeof STATUSES)[number]; recorded_at: Date; warning?: string;
};
type Parsed = Rec | Att;

const isObj = (v: unknown): v is Record<string, unknown> => typeof v === 'object' && v !== null && !Array.isArray(v);
const int = (v: unknown, field: string) => {
  if (typeof v !== 'number' || !Number.isInteger(v)) throw bad(field);
  return v;
};
const uuid = (v: unknown, field: string) => {
  if (typeof v !== 'string' || !UUID_RE.test(v)) throw bad(field);
  return v.toLowerCase();
};
function eventId(v: unknown) {
  if (typeof v !== 'string' || !UUIDV7_RE.test(v)) throw new Reject('INVALID_ID', 'id');
  return v.toLowerCase();
}
function recordedAt(v: unknown, now: number) {
  if (typeof v !== 'string' || !ISO_RE.test(v) || Number.isNaN(Date.parse(v))) throw bad('recorded_at');
  const t = Date.parse(v);
  return t > now + CLOCK_TOLERANCE_MS ? { at: new Date(now), warning: 'CLOCK_ADJUSTED' } : { at: new Date(t), warning: undefined };
}
function sessionDate(v: unknown) {
  const m = typeof v === 'string' ? DATE_RE.exec(v) : null;
  if (!m) throw bad('session_date');
  const d = new Date(Date.UTC(+m[1], +m[2] - 1, +m[3]));
  if (d.getUTCFullYear() !== +m[1] || d.getUTCMonth() !== +m[2] - 1 || d.getUTCDate() !== +m[3]) throw bad('session_date');
  return d;
}
const slot = (v: unknown) => {
  const n = int(v, 'session_slot');
  if (n < 1 || n > 2) throw bad('session_slot');
  return n;
};

/** Shape checks only; anything that needs the database is checked afterwards. */
function parse(raw: unknown, index: number, now: number): Parsed {
  if (!isObj(raw) || !isObj(raw.data)) throw bad('data');
  if (raw.entity !== 'recitation' && raw.entity !== 'attendance') throw new Reject('UNKNOWN_ENTITY', 'entity');
  if (raw.schema_version !== 1) throw new Reject('UNSUPPORTED_SCHEMA', 'schema_version');
  const d = raw.data;
  const id = eventId(d.id);
  const clock = recordedAt(d.recorded_at, now);
  if (raw.entity === 'attendance') {
    if (!STATUSES.includes(d.status as never)) throw bad('status');
    return {
      kind: 'attendance', index, id, student_id: uuid(d.student_id, 'student_id'), halaqa_id: uuid(d.halaqa_id, 'halaqa_id'),
      session_date: sessionDate(d.session_date), session_slot: d.session_slot === undefined ? 1 : slot(d.session_slot),
      status: d.status as Att['status'], recorded_at: clock.at, warning: clock.warning,
    };
  }
  if (!TYPES.includes(d.type as never)) throw bad('type');
  const type = d.type as Rec['type'];
  const grade = int(d.grade, 'grade');
  if (grade < 1 || grade > 5) throw bad('grade');
  const tags = d.error_tags ?? [];
  if (!Array.isArray(tags) || tags.some((t) => typeof t !== 'string' || !TAGS.includes(t))) throw bad('error_tags');
  if (d.note != null && (typeof d.note !== 'string' || d.note.length > 500)) throw bad('note');
  let corrects: string | null = null;
  if (d.corrects_event_id != null) corrects = uuid(d.corrects_event_id, 'corrects_event_id');
  if (type === 'correction' && !corrects) throw bad('corrects_event_id');
  if (type !== 'correction' && corrects) throw bad('corrects_event_id');
  return {
    kind: 'recitation', index, id, student_id: uuid(d.student_id, 'student_id'), halaqa_id: uuid(d.halaqa_id, 'halaqa_id'), type,
    corrects_event_id: corrects, session_slot: d.session_slot == null ? null : slot(d.session_slot),
    from: [int(d.from_surah, 'from_surah'), int(d.from_ayah, 'from_ayah')], to: [int(d.to_surah, 'to_surah'), int(d.to_ayah, 'to_ayah')],
    grade, error_tags: tags as string[], note: (d.note as string | null | undefined) ?? null, recorded_at: clock.at, warning: clock.warning,
    // the edition id is checked against the school's edition in the second pass
    ...({ edition: d.mushaf_edition_id } as object),
  } as Rec;
}

@Injectable()
export class SyncService {
  private readonly log = new Logger(SyncService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly progress: ProgressService,
    private readonly notifications: NotificationsService,
  ) {}

  async push(schoolId: string, user: AuthUser, body: unknown): Promise<{ results: EventResult[] }> {
    const env = this.envelope(body);
    const now = Date.now();
    const results: EventResult[] = env.events.map((_, index) => ({ index, id: null, status: 'rejected' as const }));
    const fail = (i: number, id: string | null, e: Reject) => {
      results[i] = { index: i, id, status: 'rejected', error: e.code, ...(e.field && e.code === 'INVALID_FIELD' ? { field: e.field } : {}) };
    };

    const parsed: Parsed[] = [];
    env.events.forEach((raw, i) => {
      const rawId = isObj(raw) && isObj(raw.data) && typeof raw.data.id === 'string' ? raw.data.id : null;
      try {
        parsed.push(parse(raw, i, now));
      } catch (e) {
        if (!(e instanceof Reject)) throw e;
        fail(i, rawId, e);
      }
    });

    // Filled inside the transaction, used once it has committed.
    const touched = new Set<string>();
    const absences: { student_id: string; date: string; slot: number }[] = [];
    await this.prisma.withSchool(
      schoolId,
      async (tx) => {
        const membership = await tx.membership.findFirst({
          where: { user_id: user.id, school_id: schoolId, role: { in: ['teacher', 'school_admin'] }, status: 'active' },
          orderBy: { role: 'desc' },
        });
        if (!membership) throw new AppError(403, 'FORBIDDEN', 'Your role does not allow this action');
        const admin = isAdmin(user, schoolId);
        const taught = new Set(admin ? [] : await teachingHalaqaIds(tx, user, schoolId));

        const school = await tx.school.findUniqueOrThrow({ where: { id: schoolId } });
        const surahs = new Map((await tx.editionSurah.findMany({ where: { edition_id: school.mushaf_edition_id } })).map((s) => [s.surah, s.ayah_count]));

        const studentIds = [...new Set(parsed.map((p) => p.student_id))];
        const halaqaIds = [...new Set(parsed.map((p) => p.halaqa_id))];
        const students = new Set((await tx.student.findMany({ where: { id: { in: studentIds } }, select: { id: true } })).map((s) => s.id));
        const halaqat = new Set((await tx.halaqa.findMany({ where: { id: { in: halaqaIds } }, select: { id: true } })).map((h) => h.id));
        const enrolled = new Set(
          (await tx.enrollment.findMany({ where: { student_id: { in: studentIds }, halaqa_id: { in: halaqaIds } }, select: { student_id: true, halaqa_id: true } })).map((e) => `${e.student_id}|${e.halaqa_id}`),
        );
        const targetIds = [...new Set(parsed.flatMap((p) => (p.kind === 'recitation' && p.corrects_event_id ? [p.corrects_event_id] : [])))];
        const targets = new Map((await tx.recitationEvent.findMany({ where: { id: { in: targetIds } }, select: { id: true, student_id: true } })).map((t) => [t.id, t.student_id]));

        const accepted: Parsed[] = [];
        const inBatch = new Map<string, string>();
        for (const p of parsed) {
          try {
            if (p.kind === 'recitation') {
              if ((p as unknown as { edition: unknown }).edition !== school.mushaf_edition_id) throw new Reject('EDITION_MISMATCH', 'mushaf_edition_id');
              this.checkRange(p, surahs);
            }
            if (!students.has(p.student_id)) throw new Reject('UNKNOWN_STUDENT');
            if (!halaqat.has(p.halaqa_id)) throw new Reject('UNKNOWN_HALAQA');
            if (!admin && !taught.has(p.halaqa_id)) throw new Reject('NOT_YOUR_HALAQA');
            if (!enrolled.has(`${p.student_id}|${p.halaqa_id}`)) throw new Reject('STUDENT_NOT_IN_HALAQA');
            if (p.kind === 'recitation' && p.corrects_event_id) {
              const owner = targets.get(p.corrects_event_id) ?? inBatch.get(p.corrects_event_id);
              if (owner !== p.student_id) throw new Reject('CORRECTION_TARGET_INVALID', 'corrects_event_id');
            }
            accepted.push(p);
            if (p.kind === 'recitation') inBatch.set(p.id, p.student_id);
          } catch (e) {
            if (!(e instanceof Reject)) throw e;
            fail(p.index, p.id, e);
          }
        }

        const recs = accepted.filter((p): p is Rec => p.kind === 'recitation');
        const atts = accepted.filter((p): p is Att => p.kind === 'attendance');
        const common = { school_id: schoolId, device_id: env.device_id, app_version: env.app_version };
        const insertedRec = new Set(
          (await tx.recitationEvent.createManyAndReturn({
            data: recs.map((r) => ({
              ...common, id: r.id, student_id: r.student_id, halaqa_id: r.halaqa_id, teacher_membership_id: membership.id, type: r.type,
              corrects_event_id: r.corrects_event_id, mushaf_edition_id: school.mushaf_edition_id, session_slot: r.session_slot,
              from_surah: r.from[0], from_ayah: r.from[1], to_surah: r.to[0], to_ayah: r.to[1], grade: r.grade,
              error_tags: r.error_tags, note: r.note, recorded_at: r.recorded_at, schema_version: 1,
            })),
            skipDuplicates: true,
            select: { id: true },
          })).map((r) => r.id),
        );
        const insertedAtt = new Set(
          (await tx.attendanceEvent.createManyAndReturn({
            data: atts.map((a) => ({ ...common, id: a.id, student_id: a.student_id, halaqa_id: a.halaqa_id, session_date: a.session_date, session_slot: a.session_slot, status: a.status, recorded_at: a.recorded_at })),
            skipDuplicates: true,
            select: { id: true },
          })).map((r) => r.id),
        );

        // Not inserted: either this school already has it (duplicate) or another school owns the id (RLS hides it from us).
        const missRec = recs.filter((r) => !insertedRec.has(r.id)).map((r) => r.id);
        const missAtt = atts.filter((a) => !insertedAtt.has(a.id)).map((a) => a.id);
        const mine = new Set([
          ...(missRec.length ? (await tx.recitationEvent.findMany({ where: { id: { in: missRec } }, select: { id: true } })).map((r) => r.id) : []),
          ...(missAtt.length ? (await tx.attendanceEvent.findMany({ where: { id: { in: missAtt } }, select: { id: true } })).map((r) => r.id) : []),
        ]);
        for (const p of accepted) {
          // Duplicates count too: a repeated push repairs anything the first attempt did not finish.
          if (!mine.has(p.id) && !insertedRec.has(p.id) && !insertedAtt.has(p.id)) continue;
          touched.add(p.student_id);
          if (p.kind === 'attendance' && p.status === 'absent') {
            absences.push({ student_id: p.student_id, date: new Date(p.session_date).toISOString().slice(0, 10), slot: p.session_slot });
          }
        }

        const seen = new Set<string>();
        for (const p of accepted) {
          const inserted = (p.kind === 'recitation' ? insertedRec : insertedAtt).has(p.id) && !seen.has(p.id);
          seen.add(p.id);
          if (inserted) results[p.index] = { index: p.index, id: p.id, status: 'accepted', ...(p.warning ? { warning: p.warning } : {}) };
          else if (mine.has(p.id) || seen.has(p.id)) results[p.index] = { index: p.index, id: p.id, status: 'duplicate' };
          if (!inserted && !mine.has(p.id)) fail(p.index, p.id, new Reject('ID_CONFLICT'));
        }

        if (insertedRec.size) await SchoolsService.lockRiwayah(tx, schoolId);
        const rejected = results.filter((r) => r?.status === 'rejected').length;
        // The pilot report asks by the school's own date, so the day is counted the same way.
        const day = new Date(localTime(new Date(), school.timezone).date);
        await tx.syncDailyStat.upsert({
          where: { school_id_day: { school_id: schoolId, day } },
          create: { school_id: schoolId, day, events: env.events.length, rejected },
          update: { events: { increment: env.events.length }, rejected: { increment: rejected } },
        });
        await tx.syncCursor.upsert({
          where: { device_id_user_id_school_id: { device_id: env.device_id, user_id: user.id, school_id: schoolId } },
          create: { device_id: env.device_id, user_id: user.id, school_id: schoolId, last_seen_app_version: env.app_version },
          update: { last_seen_app_version: env.app_version },
        });
      },
      { timeout: 30_000 },
    );
    // The records are saved; a failure here must not make the device think otherwise. The next push or the
    // nightly job brings the derived data up to date.
    try {
      await this.progress.recompute(schoolId, [...touched]);
      await this.notifications.absences(schoolId, absences);
    } catch (e) {
      this.log.error(`after push: ${(e as Error).message}`);
    }
    return { results };
  }

  private checkRange(r: Rec, surahs: Map<number, number>) {
    for (const [s, a] of [r.from, r.to]) {
      const count = surahs.get(s);
      if (count === undefined || a < 1 || a > count) throw new Reject('INVALID_RANGE');
    }
    if (r.from[0] > r.to[0] || (r.from[0] === r.to[0] && r.from[1] > r.to[1])) throw new Reject('INVALID_RANGE');
  }

  private envelope(body: unknown) {
    const err = (field: string) => new AppError(422, 'VALIDATION_FAILED', `Invalid ${field}`, [{ field }]);
    if (!isObj(body)) throw err('body');
    const { device_id, app_version, events } = body;
    if (typeof device_id !== 'string' || !device_id || device_id.length > 100) throw err('device_id');
    if (typeof app_version !== 'string' || !semver.valid(app_version)) throw err('app_version');
    if (!Array.isArray(events) || events.length < 1 || events.length > MAX_BATCH) throw err('events');
    return { device_id, app_version, events: events as unknown[] };
  }
}
