import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { randomUUID } from 'node:crypto';
import { adminPool, appPool, withSchool } from '../helpers/db.js';

const admin = adminPool();
const app = appPool();
const schoolA = randomUUID();
const schoolB = randomUUID();
const studentA = randomUUID();
const studentB = randomUUID();
let edition = '';

// T200/T201: the daily-record tables. Events are append-only; every table is isolated per school.
const EVENT_TABLES = ['recitation_events', 'attendance_events'];
const SCOPED = ['recitation_events', 'attendance_events', 'memorization_plans', 'student_progress', 'daily_school_stats', 'sync_cursors', 'guardian_notification_prefs'];

const recitation = (id: string, school: string, student: string) =>
  [`INSERT INTO recitation_events (id, school_id, student_id, halaqa_id, teacher_membership_id, type, mushaf_edition_id, from_surah, from_ayah, to_surah, to_ayah, grade, recorded_at, device_id, app_version, schema_version)
    VALUES ($1,$2,$3,$4,$5,'new',$6,2,1,2,5,4,now(),'dev','1.0.0',1)`, [id, school, student, randomUUID(), randomUUID(), edition]] as const;
const attendance = (id: string, school: string, student: string) =>
  [`INSERT INTO attendance_events (id, school_id, student_id, halaqa_id, session_date, status, recorded_at, device_id, app_version)
    VALUES ($1,$2,$3,$4,current_date,'present',now(),'dev','1.0.0')`, [id, school, student, randomUUID()]] as const;

describe('daily-record tables: append-only and isolated (T201)', () => {
  const recA = randomUUID();
  const recB = randomUUID();
  const attA = randomUUID();

  beforeAll(async () => {
    edition = randomUUID();
    await admin.query(`INSERT INTO mushaf_editions (id, code, riwayah, name) VALUES ($1,$2,'qalun','t')`, [edition, `t-${edition}`]);
    for (const [id, n] of [[schoolA, 'A'], [schoolB, 'B']]) {
      await admin.query(`INSERT INTO schools (id, name, mushaf_edition_id) VALUES ($1,$2,$3)`, [id, `s-${n}`, edition]);
    }
    await admin.query(...recitation(recA, schoolA, studentA));
    await admin.query(...recitation(recB, schoolB, studentB));
    await admin.query(...attendance(attA, schoolA, studentA));
  });
  afterAll(async () => {
    await admin.query(`DELETE FROM recitation_events WHERE school_id = ANY($1)`, [[schoolA, schoolB]]);
    await admin.query(`DELETE FROM attendance_events WHERE school_id = ANY($1)`, [[schoolA, schoolB]]);
    await admin.query(`DELETE FROM schools WHERE id = ANY($1)`, [[schoolA, schoolB]]);
    await admin.query(`DELETE FROM mushaf_editions WHERE id = $1`, [edition]);
    await admin.end();
    await app.end();
  });

  it.each(SCOPED)('table %s has RLS enabled and forced', async (table) => {
    const { rows } = await admin.query(`SELECT relrowsecurity, relforcerowsecurity FROM pg_class WHERE relname = $1`, [table]);
    expect(rows[0]).toEqual({ relrowsecurity: true, relforcerowsecurity: true });
  });

  it.each(EVENT_TABLES)('the application user cannot UPDATE %s', async (table) => {
    await expect(withSchool(app, schoolA, (c) => c.query(`UPDATE ${table} SET device_id = 'x'`))).rejects.toThrow(/permission denied/);
  });

  it.each(EVENT_TABLES)('the application user cannot DELETE from %s', async (table) => {
    await expect(withSchool(app, schoolA, (c) => c.query(`DELETE FROM ${table}`))).rejects.toThrow(/permission denied/);
    await expect(withSchool(app, schoolA, (c) => c.query(`TRUNCATE ${table}`))).rejects.toThrow(/permission denied/);
  });

  it('the application user can append events for its own school', async () => {
    await withSchool(app, schoolA, (c) => c.query(...recitation(randomUUID(), schoolA, studentA)));
    await withSchool(app, schoolA, (c) => c.query(...attendance(randomUUID(), schoolA, studentA)));
  });

  it('a school cannot append an event for another school', async () => {
    await expect(withSchool(app, schoolA, (c) => c.query(...recitation(randomUUID(), schoolB, studentB)))).rejects.toThrow(/row-level security/);
    await expect(withSchool(app, schoolA, (c) => c.query(...attendance(randomUUID(), schoolB, studentB)))).rejects.toThrow(/row-level security/);
  });

  it('a school sees only its own events, and none without a school context', async () => {
    const a = await withSchool(app, schoolA, (c) => c.query(`SELECT id FROM recitation_events`));
    expect(a.rows.map((r) => r.id)).toContain(recA);
    expect(a.rows.map((r) => r.id)).not.toContain(recB);
    const none = await withSchool(app, null, (c) => c.query(`SELECT id FROM recitation_events`));
    expect(none.rowCount).toBe(0);
  });

  it('the same event id sent twice is stored once (ON CONFLICT DO NOTHING)', async () => {
    const id = randomUUID();
    await withSchool(app, schoolA, async (c) => {
      const [sql, params] = recitation(id, schoolA, studentA);
      await c.query(`${sql} ON CONFLICT (id) DO NOTHING`, params);
      const second = await c.query(`${sql} ON CONFLICT (id) DO NOTHING`, params);
      expect(second.rowCount).toBe(0);
    });
    const n = await admin.query(`SELECT count(*)::int AS n FROM recitation_events WHERE id = $1`, [id]);
    expect(n.rows[0].n).toBe(1);
  });

  it('rejects an invalid grade, an unknown type and an unknown attendance status', async () => {
    const bad = (extra: string) => admin.query(
      `INSERT INTO recitation_events (id, school_id, student_id, halaqa_id, teacher_membership_id, type, mushaf_edition_id, from_surah, from_ayah, to_surah, to_ayah, grade, recorded_at, device_id, app_version, schema_version)
       VALUES (gen_random_uuid(), '${schoolA}', gen_random_uuid(), gen_random_uuid(), gen_random_uuid(), ${extra})`);
    await expect(bad(`'new', '${edition}', 2,1,2,5, 6, now(), 'd','1',1`)).rejects.toThrow(/check|violates/i);
    await expect(bad(`'new', '${edition}', 2,1,2,5, 0, now(), 'd','1',1`)).rejects.toThrow(/check|violates/i);
    await expect(bad(`'bogus', '${edition}', 2,1,2,5, 3, now(), 'd','1',1`)).rejects.toThrow(/invalid input value/i);
    await expect(admin.query(`INSERT INTO attendance_events (id, school_id, student_id, halaqa_id, session_date, status, recorded_at, device_id, app_version) VALUES (gen_random_uuid(), '${schoolA}', gen_random_uuid(), gen_random_uuid(), current_date, 'sleeping', now(), 'd','1')`)).rejects.toThrow(/invalid input value/i);
  });

  it('a correction names the event it corrects, and only a correction may', async () => {
    const mk = (type: string, corrects: string | null) => admin.query(
      `INSERT INTO recitation_events (id, school_id, student_id, halaqa_id, teacher_membership_id, type, corrects_event_id, mushaf_edition_id, from_surah, from_ayah, to_surah, to_ayah, grade, recorded_at, device_id, app_version, schema_version)
       VALUES (gen_random_uuid(), $1, gen_random_uuid(), gen_random_uuid(), gen_random_uuid(), $2, $3, $4, 2,1,2,5, 3, now(), 'd','1',1)`, [schoolA, type, corrects, edition]);
    await expect(mk('correction', null)).rejects.toThrow(/check|violates/i);
    await expect(mk('new', recA)).rejects.toThrow(/check|violates/i);
    await mk('correction', recA);
  });
});
