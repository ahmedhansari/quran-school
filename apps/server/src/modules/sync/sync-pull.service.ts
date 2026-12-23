import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { isAdmin, teachingHalaqaIds } from '../halaqat/halaqat.service.js';

export const DEFAULT_LIMIT = 1000;
const NIL = '00000000-0000-0000-0000-000000000000';
const EPOCH = '1970-01-01T00:00:00.000000Z';
const CURSOR_RE = /^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,6})?(?:Z|[+-]\d{2}:\d{2}))(?:\|([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}))?$/i;
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

type Ev = { id: string; received_at: string };
export type PullQuery = { since?: string; limit?: string; halaqa_ids?: string; device_id?: string };

const bad = (field: string) => new AppError(422, 'VALIDATION_FAILED', `Invalid ${field}`, [{ field }]);
/** Same order as the database: timestamp (microseconds, same format), then uuid text. */
const cmp = (a: Ev, b: Ev) => (a.received_at < b.received_at ? -1 : a.received_at > b.received_at ? 1 : a.id < b.id ? -1 : a.id > b.id ? 1 : 0);

@Injectable()
export class SyncPullService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Events are paged by (received_at, id) so a batch that shares one received_at can be cut in the middle
   * without losing or repeating anything. The cursor is the last event's `received_at|id`, in microseconds.
   * Students, enrollments, plans and flags carry no change marker, so they are sent in full on every page:
   * they are small (the teacher's own halaqat only) and the app upserts them.
   */
  async pull(schoolId: string, user: AuthUser, q: PullQuery) {
    const limit = q.limit === undefined ? DEFAULT_LIMIT : Number(q.limit);
    if (!/^\d+$/.test(String(q.limit ?? '1')) || !Number.isInteger(limit) || limit < 1 || limit > DEFAULT_LIMIT) throw bad('limit');
    let at = EPOCH;
    let after = NIL;
    if (q.since !== undefined) {
      const m = CURSOR_RE.exec(q.since);
      if (!m || Number.isNaN(Date.parse(m[1]))) throw bad('since');
      at = m[1];
      after = m[2]?.toLowerCase() ?? NIL;
    }
    const held = q.halaqa_ids ? q.halaqa_ids.split(',') : [];
    if (held.length > 200 || held.some((h) => !UUID_RE.test(h))) throw bad('halaqa_ids');
    if (q.device_id !== undefined && (!q.device_id || q.device_id.length > 100)) throw bad('device_id');

    const serverTime = new Date();
    return this.prisma.withSchool(schoolId, async (tx) => {
      const scope = isAdmin(user, schoolId)
        ? (await tx.halaqa.findMany({ select: { id: true } })).map((h) => h.id)
        : await teachingHalaqaIds(tx, user, schoolId);
      const inScope = new Set(scope);
      const removed = [...new Set(held.map((h) => h.toLowerCase()))].filter((h) => !inScope.has(h));

      const today = new Date(serverTime.toISOString().slice(0, 10));
      const enrollments = await tx.enrollment.findMany({
        where: { halaqa_id: { in: scope }, OR: [{ to_date: null }, { to_date: { gt: today } }] },
        select: { id: true, student_id: true, halaqa_id: true, from_date: true, to_date: true },
        orderBy: { id: 'asc' },
      });
      const studentIds = [...new Set(enrollments.map((e) => e.student_id))];
      const students = await tx.student.findMany({
        where: { id: { in: studentIds } },
        select: { id: true, global_student_id: true, full_name: true, gender: true, birth_date: true, status: true },
        orderBy: { id: 'asc' },
      });
      const plans = (await tx.memorizationPlan.findMany({ where: { student_id: { in: studentIds } }, orderBy: { student_id: 'asc' } }))
        .map((p) => ({ ...p, major_review_juz: Number(p.major_review_juz) }));
      const flags = Object.fromEntries((await tx.featureFlag.findMany({ orderBy: { feature: 'asc' } })).map((f) => [f.feature, f.enabled]));

      const halaqat = await tx.halaqa.findMany({
        where: { id: { in: scope } },
        select: { id: true, name: true, schedule: true },
        orderBy: [{ name: 'asc' }, { id: 'asc' }],
      });
      const { mushaf_edition } = await tx.school.findFirstOrThrow({
        where: { id: schoolId },
        select: { mushaf_edition: { select: { id: true, code: true } } },
      });

      const recitations = await tx.$queryRaw<(Ev & Record<string, unknown>)[]>`
        SELECT id::text, student_id::text, halaqa_id::text, teacher_membership_id::text, type::text, corrects_event_id::text,
               mushaf_edition_id::text, session_slot, from_surah, from_ayah, to_surah, to_ayah, grade, error_tags, note,
               recorded_at, to_char(received_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') AS received_at, device_id, app_version, schema_version
          FROM recitation_events
         WHERE halaqa_id = ANY(${scope}::uuid[]) AND (received_at, id) > (${at}::timestamptz, ${after}::uuid)
         ORDER BY received_at, id LIMIT ${limit + 1}`;
      const attendances = await tx.$queryRaw<(Ev & Record<string, unknown>)[]>`
        SELECT id::text, student_id::text, halaqa_id::text, to_char(session_date, 'YYYY-MM-DD') AS session_date, session_slot,
               status::text, recorded_at, to_char(received_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') AS received_at, device_id, app_version
          FROM attendance_events
         WHERE halaqa_id = ANY(${scope}::uuid[]) AND (received_at, id) > (${at}::timestamptz, ${after}::uuid)
         ORDER BY received_at, id LIMIT ${limit + 1}`;

      const merged = [...recitations.map((e) => ({ t: 'r' as const, e })), ...attendances.map((e) => ({ t: 'a' as const, e }))].sort((x, y) => cmp(x.e, y.e));
      const page = merged.slice(0, limit);
      const last = page[page.length - 1]?.e;

      if (q.device_id) {
        const data = { device_id: q.device_id, user_id: user.id, school_id: schoolId };
        await tx.syncCursor.upsert({
          where: { device_id_user_id_school_id: data },
          create: { ...data, last_pulled_at: serverTime },
          update: { last_pulled_at: serverTime },
        });
      }
      return {
        changes: {
          students, enrollments, plans, halaqat,
          school: { mushaf_edition_id: mushaf_edition.id, mushaf_edition_code: mushaf_edition.code },
          recitation_events: page.filter((x) => x.t === 'r').map((x) => x.e),
          attendance_events: page.filter((x) => x.t === 'a').map((x) => x.e),
          feature_flags: flags,
        },
        removed: { halaqa_ids: removed },
        server_time: serverTime.toISOString(),
        next_since: last ? `${last.received_at}|${last.id}` : `${at}${after === NIL ? '' : `|${after}`}`,
        has_more: merged.length > limit,
      };
    });
  }
}
