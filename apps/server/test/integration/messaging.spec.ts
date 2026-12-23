import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { uuidv7 } from '../helpers/uuid7.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedStudent, seedUser } from '../helpers/app.js';

/** Phase 2, module 6 (specs/003-phase-2): messages between guardian and teacher or school, FR-052. */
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
let g1: { id: string; token: string };
let g2: { id: string; token: string };
let S1: string;
let S2: string;
let H1: string;
let H2: string;
let studentB: string;

const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school });
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  const token = (await http().post('/auth/login').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token as string;
  return { id: u.id, token };
}
const open = (token: string, body: Record<string, unknown>, school = A) => http().post('/messaging/threads').set(as(token, school)).send(body);
const send = (token: string, thread: string, body = 'السلام عليكم', over: Record<string, unknown> = {}, school = A) =>
  http().post(`/messaging/threads/${thread}/messages`).set(as(token, school)).send({ id: uuidv7(), body, ...over });

describe('messaging (FR-052)', () => {
  beforeAll(async () => {
    app = await createApp();
    A = (await seedSchool(admin, 'A')).id;
    B = (await seedSchool(admin, 'B')).id;
    schools.push(A, B);
    for (const s of [A, B]) await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'messaging',true)`, [s]);
    adminA = await member(A, 'school_admin');
    adminB = await member(B, 'school_admin');
    t1 = await member(A, 'teacher');
    t2 = await member(A, 'teacher');
    g1 = await member(A, 'guardian');
    g2 = await member(A, 'guardian');
    const post = async (path: string, body: object) => (await http().post(path).set(as(adminA.token, A)).send(body).expect(201)).body;
    H1 = (await post('/halaqat', { name: 'H1' })).id;
    H2 = (await post('/halaqat', { name: 'H2' })).id;
    await post(`/halaqat/${H1}/teachers`, { user_id: t1.id });
    await post(`/halaqat/${H2}/teachers`, { user_id: t2.id });
    S1 = (await post('/students', { full_name: 'Student One', gender: 'm' })).id;
    S2 = (await post('/students', { full_name: 'Student Two', gender: 'm' })).id;
    await post(`/halaqat/${H1}/enrollments`, { student_id: S1 });
    await post(`/halaqat/${H2}/enrollments`, { student_id: S2 });
    await admin.query(`INSERT INTO guardian_links (guardian_user_id, student_id, school_id) VALUES ($1,$2,$3),($4,$5,$3)`, [g1.id, S1, A, g2.id, S2]);
    studentB = await seedStudent(admin, B, 'Other School Kid');
  });
  afterAll(async () => {
    await admin.query(`DELETE FROM message_reads WHERE school_id = ANY($1)`, [schools]);
    await admin.query(`DELETE FROM messages WHERE school_id = ANY($1)`, [schools]);
    await admin.query(`DELETE FROM message_threads WHERE school_id = ANY($1)`, [schools]);
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
  });

  it('is off until the school switches the feature on', async () => {
    await admin.query(`UPDATE feature_flags SET enabled = false WHERE school_id = $1 AND feature = 'messaging'`, [A]);
    await http().get('/messaging/threads').set(as(g1.token, A)).expect(403);
    await admin.query(`UPDATE feature_flags SET enabled = true WHERE school_id = $1 AND feature = 'messaging'`, [A]);
  });

  it('shows a guardian only their children\'s teachers and the administration (scenario 1)', async () => {
    const c = (await http().get('/messaging/contacts').set(as(g1.token, A)).expect(200)).body.items;
    expect(c).toHaveLength(1);
    expect(c[0].student_id).toBe(S1);
    expect(c[0].teachers.map((t: { user_id: string }) => t.user_id)).toEqual([t1.id]);
    expect(c[0].administration).toBe(true);
    await http().get('/messaging/contacts').set(as(t1.token, A)).expect(403);
  });

  it('opens a thread once, with the teacher or with the administration (FR-052b)', async () => {
    const a = (await open(g1.token, { student_id: S1, teacher_user_id: t1.id }).expect(201)).body;
    const again = (await open(g1.token, { student_id: S1, teacher_user_id: t1.id }).expect(201)).body;
    expect(again.id).toBe(a.id);
    const adm = (await open(g1.token, { student_id: S1 }).expect(201)).body;
    expect(adm.id).not.toBe(a.id);
    expect((await open(g1.token, { student_id: S1 }).expect(201)).body.id).toBe(adm.id);
    await open(g1.token, { student_id: S1, teacher_user_id: t2.id }).expect(404); // not this child's teacher
    await open(g1.token, { student_id: S2, teacher_user_id: t2.id }).expect(404); // not this guardian's child
    await open(g1.token, { student_id: studentB, teacher_user_id: t1.id }).expect(404);
    await open(t1.token, { student_id: S1 }).expect(403); // teachers do not start threads
    await open(adminB.token, { student_id: S1 }, B).expect(403);
  });

  it('carries text between the two sides, once per id', async () => {
    const th = (await open(g1.token, { student_id: S1, teacher_user_id: t1.id })).body.id;
    const m = { id: uuidv7() };
    await send(g1.token, th, 'كيف حال ابني؟', m).expect(201).expect((r) => expect(r.body.status).toBe('accepted'));
    await send(g1.token, th, 'كيف حال ابني؟', m).expect(201).expect((r) => expect(r.body.status).toBe('duplicate'));
    await send(t1.token, th, 'بخير والحمد لله').expect(201);
    const msgs = (await http().get(`/messaging/threads/${th}/messages`).set(as(t1.token, A)).expect(200)).body.items;
    expect(msgs.map((x: { body: string }) => x.body)).toEqual(['كيف حال ابني؟', 'بخير والحمد لله']);
    await send(g1.token, th, '').expect(422);
    await send(g1.token, th, 'x'.repeat(1001)).expect(422);
    // text only (FR-052a): an unknown field such as an attachment is dropped, never stored
    const sent = await send(g1.token, th, 'hi', { attachment: 'x' }).expect(201);
    expect((await admin.query(`SELECT * FROM messages WHERE id = $1`, [sent.body.id])).rows[0]).not.toHaveProperty('attachment');
  });

  it('keeps other people out of a thread', async () => {
    const th = (await open(g1.token, { student_id: S1, teacher_user_id: t1.id })).body.id;
    for (const t of [g2.token, t2.token]) {
      await http().get(`/messaging/threads/${th}/messages`).set(as(t, A)).expect(404);
      await send(t, th).expect(404);
    }
    await http().get(`/messaging/threads/${th}/messages`).set(as(adminB.token, B)).expect(404);
  });

  it('lists each side\'s threads with unread counts, and marks them read', async () => {
    const th = (await open(g1.token, { student_id: S1, teacher_user_id: t1.id })).body.id;
    await send(t1.token, th, 'رسالة جديدة').expect(201);
    const mine = (await http().get('/messaging/threads').set(as(g1.token, A)).expect(200)).body.items.find((x: { id: string }) => x.id === th);
    expect(mine.unread).toBeGreaterThan(0);
    expect(mine.school_can_review).toBe(true); // both sides are told in advance
    await http().post(`/messaging/threads/${th}/read`).set(as(g1.token, A)).expect(201);
    expect((await http().get('/messaging/threads').set(as(g1.token, A))).body.items.find((x: { id: string }) => x.id === th).unread).toBe(0);
    const theirs = (await http().get('/messaging/threads').set(as(t1.token, A)).expect(200)).body.items;
    expect(theirs.some((x: { id: string }) => x.id === th)).toBe(true);
    expect((await http().get('/messaging/threads').set(as(g2.token, A))).body.items.some((x: { id: string }) => x.id === th)).toBe(false);
  });

  it('lets the administration answer threads addressed to it, and review any thread with a record (scenario 3)', async () => {
    const adm = (await open(g1.token, { student_id: S1 })).body.id;
    await send(g1.token, adm, 'سؤال للإدارة').expect(201);
    await send(adminA.token, adm, 'أهلا').expect(201);
    const direct = (await open(g1.token, { student_id: S1, teacher_user_id: t1.id })).body.id;
    await send(adminA.token, direct, 'x').expect(403); // reads, does not write into a teacher's thread
    const before = (await admin.query(`SELECT count(*)::int AS n FROM audit_log WHERE school_id = $1 AND action = 'message.admin_read'`, [A])).rows[0].n;
    await http().get(`/messaging/admin/threads/${direct}/messages`).set(as(adminA.token, A)).expect(200);
    expect((await admin.query(`SELECT count(*)::int AS n FROM audit_log WHERE school_id = $1 AND action = 'message.admin_read'`, [A])).rows[0].n).toBe(before + 1);
    expect((await http().get('/messaging/admin/threads').set(as(adminA.token, A)).expect(200)).body.items.length).toBeGreaterThanOrEqual(2);
    await http().get('/messaging/admin/threads').set(as(t1.token, A)).expect(403);
    await http().get(`/messaging/admin/threads/${direct}/messages`).set(as(g1.token, A)).expect(403);
  });

  it('stops new messages with a teacher once the child has moved to another halaqa (scenario 2)', async () => {
    const th = (await open(g1.token, { student_id: S1, teacher_user_id: t1.id })).body.id;
    await admin.query(`UPDATE enrollments SET to_date = CURRENT_DATE WHERE student_id = $1 AND to_date IS NULL`, [S1]);
    await http().post(`/halaqat/${H2}/enrollments`).set(as(adminA.token, A)).send({ student_id: S1 }).expect(201);
    await send(g1.token, th).expect(409).expect((r) => expect(r.body.code ?? r.body.error?.code).toBe('THREAD_CLOSED'));
    await send(t1.token, th).expect(409);
    await open(g1.token, { student_id: S1, teacher_user_id: t1.id }).expect(404);
    const listed = (await http().get('/messaging/threads').set(as(g1.token, A))).body.items.find((x: { id: string }) => x.id === th);
    expect(listed.can_send).toBe(false);
    // the old messages can still be read, and the new teacher can be messaged
    await http().get(`/messaging/threads/${th}/messages`).set(as(g1.token, A)).expect(200);
    await open(g1.token, { student_id: S1, teacher_user_id: t2.id }).expect(201);
  });

  it('keeps messages append-only', async () => {
    const { rows } = await admin.query(`SELECT has_table_privilege('app_user','messages','UPDATE') AS u, has_table_privilege('app_user','messages','DELETE') AS d`);
    expect(rows[0]).toEqual({ u: false, d: false });
  });

  it('lets the admin set the hours teachers receive alerts (FR-052c)', async () => {
    expect((await http().get('/messaging/settings').set(as(adminA.token, A)).expect(200)).body).toEqual({ hours_start: '08:00', hours_end: '20:00' });
    await http().put('/messaging/settings').set(as(t1.token, A)).send({ hours_start: '09:00', hours_end: '17:00' }).expect(403);
    await http().put('/messaging/settings').set(as(adminA.token, A)).send({ hours_start: '17:00', hours_end: '09:00' }).expect(422);
    await http().put('/messaging/settings').set(as(adminA.token, A)).send({ hours_start: '09:00', hours_end: '17:00' }).expect(200);
    expect((await http().get('/messaging/settings').set(as(adminA.token, A))).body).toEqual({ hours_start: '09:00', hours_end: '17:00' });
  });
});
