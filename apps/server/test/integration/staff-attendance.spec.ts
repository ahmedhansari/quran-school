import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { uuidv7 } from '../helpers/uuid7.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';
import { addDays, localTime } from '../../src/modules/notifications/local-time.js';

/** Phase 2, module 3 (specs/003-phase-2): staff attendance, FR-042. */
const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A: string;
let B: string;
let adminA: { id: string; token: string };
let adminB: { id: string; token: string };
let t1: { id: string; token: string };
let t2: { id: string; token: string };
let guardian: { id: string; token: string };
let H1: string;

const today = localTime(new Date(), 'Africa/Tripoli').date;
const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school });
async function member(school: string, role: string) {
  const u = await seedUser(admin, { name: `${role}-${users.length}` });
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  const token = (await http().post('/auth/login').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token as string;
  return { id: u.id, token };
}
const mark = (user: string, status: string, over: Record<string, unknown> = {}, token = adminA.token, school = A) =>
  http().post('/staff-attendance').set(as(token, school)).send({ id: uuidv7(), user_id: user, session_date: today, status, recorded_at: new Date().toISOString(), ...over });
const day = async (date = today, token = adminA.token) => (await http().get(`/staff-attendance?date=${date}`).set(as(token, A)).expect(200)).body.items as
  { user_id: string; status: string; recorded_today: boolean }[];

describe('staff attendance (FR-042)', () => {
  beforeAll(async () => {
    app = await createApp();
    A = (await seedSchool(admin, 'A')).id;
    B = (await seedSchool(admin, 'B')).id;
    schools.push(A, B);
    await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'staff_attendance',true)`, [A]);
    await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'staff_attendance',true)`, [B]);
    adminA = await member(A, 'school_admin');
    adminB = await member(B, 'school_admin');
    t1 = await member(A, 'teacher');
    t2 = await member(A, 'teacher');
    guardian = await member(A, 'guardian');
    H1 = (await http().post('/halaqat').set(as(adminA.token, A)).send({ name: 'H1' }).expect(201)).body.id;
    await http().post(`/halaqat/${H1}/teachers`).set(as(adminA.token, A)).send({ user_id: t1.id }).expect(201);
  });
  afterAll(async () => {
    await admin.query(`DELETE FROM staff_attendance_events WHERE school_id = ANY($1)`, [schools]);
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
  });

  it('is off until the school switches the feature on', async () => {
    await admin.query(`UPDATE feature_flags SET enabled = false WHERE school_id = $1 AND feature = 'staff_attendance'`, [A]);
    await http().get('/staff-attendance').set(as(adminA.token, A)).expect(403);
    await admin.query(`UPDATE feature_flags SET enabled = true WHERE school_id = $1 AND feature = 'staff_attendance'`, [A]);
  });

  it('lists everyone present by default (scenario 1)', async () => {
    const rows = await day();
    expect(rows.map((r) => r.user_id)).toEqual(expect.arrayContaining([adminA.id, t1.id, t2.id]));
    expect(rows.map((r) => r.user_id)).not.toContain(guardian.id);
    expect(rows.every((r) => r.status === 'present')).toBe(true);
  });

  it('records absent, late and excused, by the school admin only', async () => {
    await mark(t1.id, 'absent').expect(201).expect((r) => expect(r.body.status).toBe('accepted'));
    await mark(t2.id, 'late').expect(201);
    expect((await day()).find((r) => r.user_id === t1.id)?.status).toBe('absent');
    await mark(t1.id, 'present', {}, t2.token).expect(403);
    await mark(t1.id, 'present', {}, guardian.token).expect(403);
    await mark(t1.id, 'sleeping').expect(422);
    await mark(t1.id, 'present', { session_date: addDays(today, 3) }).expect(422);
    await mark(t1.id, 'present', { id: 'abc' }).expect(422);
    await mark(guardian.id, 'present').expect(404); // not staff
  });

  it('saves a repeated send once', async () => {
    const id = uuidv7();
    await mark(t2.id, 'excused', { id }).expect(201);
    await mark(t2.id, 'excused', { id }).expect(201).expect((r) => expect(r.body.status).toBe('duplicate'));
    expect((await admin.query(`SELECT count(*)::int AS n FROM staff_attendance_events WHERE id = $1`, [id])).rows[0].n).toBe(1);
  });

  it('keeps the earlier record when corrected (scenario 3)', async () => {
    const before = (await admin.query(`SELECT count(*)::int AS n FROM staff_attendance_events WHERE school_id = $1`, [A])).rows[0].n;
    await mark(t1.id, 'present', { recorded_at: new Date(Date.now() + 1000).toISOString() }).expect(201);
    expect((await admin.query(`SELECT count(*)::int AS n FROM staff_attendance_events WHERE school_id = $1`, [A])).rows[0].n).toBe(before + 1);
    expect((await day()).find((r) => r.user_id === t1.id)?.status).toBe('present');
    const { rows } = await admin.query(`SELECT has_table_privilege('app_user','staff_attendance_events','UPDATE') AS u, has_table_privilege('app_user','staff_attendance_events','DELETE') AS d`);
    expect(rows[0]).toEqual({ u: false, d: false });
  });

  it('shows who already recorded something today (scenario 2)', async () => {
    expect((await day()).find((r) => r.user_id === t1.id)?.recorded_today).toBe(false);
    const mem = (await admin.query(`SELECT id FROM memberships WHERE user_id = $1 AND school_id = $2`, [t1.id, A])).rows[0].id;
    const s = (await http().post('/students').set(as(adminA.token, A)).send({ full_name: 'Student', gender: 'm' }).expect(201)).body.id;
    await http().post(`/halaqat/${H1}/enrollments`).set(as(adminA.token, A)).send({ student_id: s }).expect(201);
    await admin.query(
      `INSERT INTO recitation_events (id, school_id, student_id, halaqa_id, teacher_membership_id, type, mushaf_edition_id, from_surah, from_ayah, to_surah, to_ayah, grade, recorded_at, device_id, app_version, schema_version)
       SELECT $1,$2,$5,$3,$4,'new', mushaf_edition_id, 1, 1, 1, 2, 4, now(), 'd', '1.0.0', 1 FROM schools WHERE id = $2`, [uuidv7(), A, H1, mem, s]);
    expect((await day()).find((r) => r.user_id === t1.id)?.recorded_today).toBe(true);
    expect((await day()).find((r) => r.user_id === t2.id)?.recorded_today).toBe(false);
  });

  it('shows each person only their own record (FR-042b)', async () => {
    const mine = (await http().get('/staff-attendance/me').set(as(t2.token, A)).expect(200)).body.items;
    expect(mine.length).toBeGreaterThan(0);
    expect(mine.every((r: { user_id: string }) => r.user_id === t2.id)).toBe(true);
    await http().get('/staff-attendance/me').set(as(guardian.token, A)).expect(403);
    await http().get('/staff-attendance').set(as(t2.token, A)).expect(403);
  });

  it('isolates schools', async () => {
    await mark(t1.id, 'absent', {}, adminB.token, B).expect(404);
    expect((await http().get(`/staff-attendance?date=${today}`).set(as(adminB.token, B)).expect(200)).body.items.map((r: { user_id: string }) => r.user_id)).not.toContain(t1.id);
  });
});
