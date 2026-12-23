import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedStudent, seedUser } from '../helpers/app.js';
import { uuidv7 } from '../helpers/uuid7.js';
import { seedMushaf } from '../../src/modules/mushaf/seed.js';

process.env.MIN_SUPPORTED_APP_VERSION = '1.0.0';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A = '', B = '', edition = '';
let adminA = '', teacher1 = '', teacher2 = '', guardianA = '', supervisorA = '', adminB = '';
let t1User = '';
let H1 = '', H2 = '', S1 = '', S2 = '', studentB = '', halaqaB = '';

const http = () => request(app.getHttpServer());
const as = (token: string, school: string, version = '1.2.0') => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school, 'X-App-Version': version });
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  const token = (await http().post('/auth/login').set('X-App-Version', '1.2.0').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token as string;
  return { id: u.id, token };
}
const recitation = (student: string, halaqa: string, over: Record<string, unknown> = {}) => ({
  entity: 'recitation', schema_version: 1,
  data: { id: uuidv7(), student_id: student, halaqa_id: halaqa, type: 'new', mushaf_edition_id: edition, from_surah: 2, from_ayah: 1, to_surah: 2, to_ayah: 5, grade: 4, recorded_at: new Date(Date.now() - 60_000).toISOString(), ...over },
});
const attendance = (student: string, halaqa: string) => ({
  entity: 'attendance', schema_version: 1,
  data: { id: uuidv7(), student_id: student, halaqa_id: halaqa, session_date: '2026-12-10', session_slot: 1, status: 'present', recorded_at: new Date(Date.now() - 60_000).toISOString() },
});
const push = (events: unknown[], token: string, school: string) =>
  http().post('/sync/push').set(as(token, school)).send({ device_id: 'd-push', app_version: '1.2.0', events }).expect(201);
const pull = (token: string, school: string, query: Record<string, string | number> = {}) =>
  http().get('/sync/pull').set(as(token, school)).query(query);
const ids = (rows: { id: string }[]) => rows.map((r) => r.id).sort();

describe('GET /sync/pull (T212, T213)', () => {
  beforeAll(async () => {
    await seedMushaf(admin);
    app = await createApp();
    edition = (await admin.query(`SELECT id FROM mushaf_editions WHERE code = 'qalun-libya'`)).rows[0].id;
    for (const name of ['A', 'B']) {
      const s = await seedSchool(admin, name);
      await admin.query(`UPDATE schools SET mushaf_edition_id = $2 WHERE id = $1`, [s.id, edition]);
      schools.push(s.id);
      if (name === 'A') A = s.id; else B = s.id;
    }
    adminA = (await member(A, 'school_admin')).token;
    adminB = (await member(B, 'school_admin')).token;
    const t1 = await member(A, 'teacher');
    const t2 = await member(A, 'teacher');
    teacher1 = t1.token; t1User = t1.id; teacher2 = t2.token;
    guardianA = (await member(A, 'guardian')).token;
    supervisorA = (await member(A, 'supervisor')).token;
    const post = async (path: string, body: object, token = adminA, school = A) => (await http().post(path).set(as(token, school)).send(body).expect(201)).body;
    H1 = (await post('/halaqat', { name: 'Halaqa 1' })).id;
    H2 = (await post('/halaqat', { name: 'Halaqa 2' })).id;
    await post(`/halaqat/${H1}/teachers`, { user_id: t1.id });
    await post(`/halaqat/${H2}/teachers`, { user_id: t2.id });
    S1 = (await post('/students', { full_name: 'Student One', gender: 'm' })).id;
    S2 = (await post('/students', { full_name: 'Student Two', gender: 'm' })).id;
    await post(`/halaqat/${H1}/enrollments`, { student_id: S1 });
    await post(`/halaqat/${H2}/enrollments`, { student_id: S2 });
    studentB = await seedStudent(admin, B, 'Other School Kid');
    halaqaB = (await post('/halaqat', { name: 'Halaqa B' }, adminB, B)).id;
    await post(`/halaqat/${halaqaB}/enrollments`, { student_id: studentB }, adminB, B);
    const mem = (await admin.query(`SELECT id FROM memberships WHERE school_id = $1 AND role = 'school_admin' LIMIT 1`, [A])).rows[0].id;
    for (const s of [S1, S2]) {
      await admin.query(`INSERT INTO memorization_plans (student_id, school_id, direction, start_surah, start_ayah, updated_by) VALUES ($1,$2,'forward',1,1,$3)`, [s, A, mem]);
    }
    await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'guardian_portal',true)`, [A]);
  });
  afterAll(async () => {
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
    delete process.env.MIN_SUPPORTED_APP_VERSION;
  });

  it("returns only the teacher's halaqat: students, enrollments, plans, events, flags", async () => {
    const r1 = recitation(S1, H1);
    const a1 = attendance(S1, H1);
    const r2 = recitation(S2, H2);
    await push([r1, a1], teacher1, A);
    await push([r2], teacher2, A);
    await push([recitation(studentB, halaqaB)], adminB, B);
    const res = await pull(teacher1, A).expect(200);
    const c = res.body.changes;
    expect(ids(c.students)).toEqual([S1]);
    expect(c.students[0]).toMatchObject({ full_name: 'Student One' });
    expect(c.enrollments.map((e: { halaqa_id: string }) => e.halaqa_id)).toEqual([H1]);
    expect(c.plans.map((p: { student_id: string }) => p.student_id)).toEqual([S1]);
    expect(c.plans[0]).toMatchObject({ direction: 'forward', start_surah: 1, major_review_juz: 0, major_review_thumns: null, daily_new_thumns: null });
    expect(ids(c.recitation_events)).toEqual([r1.data.id]);
    expect(ids(c.attendance_events)).toEqual([a1.data.id]);
    expect(c.feature_flags).toEqual({ daily_record_v1: true, guardian_portal: true });
    expect(res.body.has_more).toBe(false);
    expect(res.body.removed).toEqual({ halaqa_ids: [] });
    expect(new Date(res.body.server_time).getTime()).toBeGreaterThan(Date.now() - 60_000);
    expect(res.body.next_since).toEqual(expect.any(String));
    const other = await pull(teacher2, A).expect(200);
    expect(ids(other.body.changes.recitation_events)).toEqual([r2.data.id]);
    expect(JSON.stringify(res.body)).not.toContain(studentB);
  });

  it('the school admin receives every halaqa of the school', async () => {
    const res = await pull(adminA, A).expect(200);
    expect(ids(res.body.changes.students)).toEqual([S1, S2].sort());
    expect(res.body.changes.recitation_events.length).toBeGreaterThanOrEqual(2);
  });

  it('an incremental pull returns only events received after the cursor', async () => {
    const first = await pull(teacher1, A).expect(200);
    const fresh = recitation(S1, H1);
    await push([fresh], teacher1, A);
    const next = await pull(teacher1, A, { since: first.body.next_since }).expect(200);
    expect(ids(next.body.changes.recitation_events)).toEqual([fresh.data.id]);
    expect(next.body.changes.attendance_events).toEqual([]);
    const again = await pull(teacher1, A, { since: next.body.next_since }).expect(200);
    expect(again.body.changes.recitation_events).toEqual([]);
    expect(again.body.has_more).toBe(false);
  });

  it('pages through a batch that shares one received_at, without losing or repeating an event', async () => {
    const batch = [...Array.from({ length: 7 }, () => recitation(S1, H1)), ...Array.from({ length: 5 }, () => attendance(S1, H1))];
    const start = (await pull(teacher1, A).expect(200)).body.next_since;
    await push(batch, teacher1, A);
    const seen: string[] = [];
    let since = start;
    let pages = 0;
    for (;;) {
      const res = await pull(teacher1, A, { since, limit: 5 }).expect(200);
      const got = [...res.body.changes.recitation_events, ...res.body.changes.attendance_events];
      expect(got.length).toBeLessThanOrEqual(5);
      seen.push(...got.map((e: { id: string }) => e.id));
      since = res.body.next_since;
      pages++;
      if (!res.body.has_more) break;
      expect(got).toHaveLength(5);
      expect(pages).toBeLessThan(10);
    }
    expect(pages).toBe(3);
    expect(seen.sort()).toEqual(batch.map((e) => e.data.id).sort());
  });

  it('plans are sent in full on every pull, so a change is never missed', async () => {
    const first = await pull(teacher1, A).expect(200);
    const again = await pull(teacher1, A, { since: first.body.next_since }).expect(200);
    expect(again.body.changes.plans.map((p: { student_id: string }) => p.student_id)).toEqual([S1]);
    await admin.query(`UPDATE memorization_plans SET start_surah = 2, updated_at = now() WHERE student_id = $1`, [S1]);
    const changed = await pull(teacher1, A, { since: first.body.next_since }).expect(200);
    expect(changed.body.changes.plans[0]).toMatchObject({ student_id: S1, start_surah: 2 });
  });

  it('reports halaqat the device holds but the teacher no longer teaches, and stops sending their data', async () => {
    const gone = randomUUID();
    const res = await pull(teacher1, A, { halaqa_ids: `${H1},${H2},${gone}` }).expect(200);
    expect(res.body.removed.halaqa_ids.sort()).toEqual([H2, gone].sort());
    await admin.query(`DELETE FROM halaqa_teachers WHERE halaqa_id = $1 AND membership_id IN (SELECT id FROM memberships WHERE user_id = $2 AND school_id = $3)`, [H1, t1User, A]);
    const after = await pull(teacher1, A, { halaqa_ids: H1 }).expect(200);
    expect(after.body.removed.halaqa_ids).toEqual([H1]);
    expect(after.body.changes.students).toEqual([]);
    expect(after.body.changes.recitation_events).toEqual([]);
    await admin.query(`INSERT INTO halaqa_teachers (halaqa_id, membership_id, school_id) SELECT $1, id, $3 FROM memberships WHERE user_id = $2 AND school_id = $3 AND role = 'teacher'`, [H1, t1User, A]);
  });

  it('a student who moved to another halaqa leaves the old halaqa and appears in the new one', async () => {
    const e = (await admin.query(`SELECT id FROM enrollments WHERE school_id = $1 AND student_id = $2 AND to_date IS NULL`, [A, S2])).rows[0].id;
    await http().post(`/enrollments/${e}/end`).set(as(adminA, A)).expect(201);
    await http().post(`/halaqat/${H1}/enrollments`).set(as(adminA, A)).send({ student_id: S2 }).expect(201);
    const t1 = await pull(teacher1, A).expect(200);
    expect(ids(t1.body.changes.students)).toEqual([S1, S2].sort());
    const t2 = await pull(teacher2, A).expect(200);
    expect(t2.body.changes.students).toEqual([]);
  });

  it('validates the query', async () => {
    await pull(teacher1, A, { limit: 0 }).expect(422);
    await pull(teacher1, A, { limit: 1001 }).expect(422);
    await pull(teacher1, A, { limit: 'abc' }).expect(422);
    await pull(teacher1, A, { since: 'yesterday' }).expect(422);
    await pull(teacher1, A, { since: '2026-12-10T10:00:00Z|not-a-uuid' }).expect(422);
    await pull(teacher1, A, { halaqa_ids: 'nope' }).expect(422);
    await pull(teacher1, A, { limit: 1000, since: '2026-12-10T10:00:00Z' }).expect(200);
  });

  it('records when the device last pulled', async () => {
    await pull(teacher1, A, { device_id: 'pull-device' }).expect(200);
    const { rows } = await admin.query(`SELECT last_pulled_at FROM sync_cursors WHERE device_id = 'pull-device' AND school_id = $1`, [A]);
    expect(rows).toHaveLength(1);
    expect(rows[0].last_pulled_at).not.toBeNull();
  });

  it('only teachers and the school admin pull; an old app gets 426; another school is 404', async () => {
    await pull(guardianA, A).expect(403);
    await pull(supervisorA, A).expect(403);
    await http().get('/sync/pull').set({ 'X-School-Id': A, 'X-App-Version': '1.2.0' }).expect(401);
    await pull(teacher1, B).expect(404);
    await http().get('/sync/pull').set(as(teacher1, A, '0.9.0')).expect(426);
  });

  it('carries the halaqa names and the school mushaf the app needs offline', async () => {
    const res = await pull(teacher1, A).expect(200);
    expect(res.body.changes.halaqat).toEqual([{ id: H1, name: 'Halaqa 1', schedule: [] }]);
    expect(res.body.changes.school).toEqual({ mushaf_edition_id: edition, mushaf_edition_code: 'qalun-libya' });
  });
});
