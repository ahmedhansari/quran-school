import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';

/** Phase 2, module 7 (specs/003-phase-2): the waiting list, FR-015. */
const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A: string;
let B: string;
let adminA: string;
let adminB: string;
let teacher: string;
let H1: string;

const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school });
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  return (await http().post('/auth/login').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token as string;
}
let n = 0;
const add = (over: Record<string, unknown> = {}, token = adminA, school = A) =>
  http().post('/waiting-list').set(as(token, school)).send({ student_name: `Student ${++n} Name`, guardian_name: 'Guardian', guardian_phone: `+21892${String(1000000 + n)}`, gender: 'm', ...over });
const list = async (q = '', token = adminA, school = A) => (await http().get(`/waiting-list${q}`).set(as(token, school)).expect(200)).body.items as { id: string; status: string; position: number; rank: number | null; student_name: string }[];

describe('waiting list (FR-015)', () => {
  beforeAll(async () => {
    app = await createApp();
    A = (await seedSchool(admin, 'A')).id;
    B = (await seedSchool(admin, 'B')).id;
    schools.push(A, B);
    for (const s of [A, B]) await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'waiting_list',true)`, [s]);
    adminA = await member(A, 'school_admin');
    adminB = await member(B, 'school_admin');
    teacher = await member(A, 'teacher');
    H1 = (await http().post('/halaqat').set(as(adminA, A)).send({ name: 'H1', max_students: 1 }).expect(201)).body.id;
  });
  afterAll(async () => {
    await admin.query(`DELETE FROM waiting_requests WHERE school_id = ANY($1)`, [schools]);
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
  });

  it('is off until the school switches the feature on, and is for the admin only', async () => {
    await admin.query(`UPDATE feature_flags SET enabled = false WHERE school_id = $1 AND feature = 'waiting_list'`, [A]);
    await add().expect(403);
    await admin.query(`UPDATE feature_flags SET enabled = true WHERE school_id = $1 AND feature = 'waiting_list'`, [A]);
    await add({}, teacher).expect(403);
    await http().get('/waiting-list').set(as(teacher, A)).expect(403);
  });

  it('gives each new request its place in the list (scenario 1)', async () => {
    const a = (await add({ student_name: 'First Child' }).expect(201)).body;
    const b = (await add({ student_name: 'Second Child' }).expect(201)).body;
    expect(b.position).toBe(a.position + 1);
    const rows = await list('?status=waiting');
    expect(rows.map((r) => r.student_name)).toEqual(['First Child', 'Second Child']);
    expect(rows.map((r) => r.rank)).toEqual([1, 2]);
  });

  it('validates the request and refuses the same child twice', async () => {
    await add({ student_name: 'x' }).expect(422);
    await add({ guardian_phone: '12345' }).expect(422);
    await add({ gender: 'z' }).expect(422);
    await add({ student_name: 'First Child', guardian_phone: (await list())[0] && (await admin.query(`SELECT guardian_phone FROM waiting_requests WHERE school_id = $1 AND student_name = 'First Child'`, [A])).rows[0].guardian_phone }).expect(409);
  });

  it('turns an accepted request into a registered student without re-entering anything (scenario 2)', async () => {
    const first = (await list('?status=waiting'))[0]!;
    const r = await http().post(`/waiting-list/${first.id}/accept`).set(as(adminA, A)).send({ halaqa_id: H1 }).expect(201);
    expect(r.body).toMatchObject({ status: 'accepted', student_id: expect.any(String) });
    const s = (await admin.query(`SELECT full_name, gender, status FROM students WHERE id = $1`, [r.body.student_id])).rows[0];
    expect(s).toEqual({ full_name: 'First Child', gender: 'm', status: 'active' });
    expect((await admin.query(`SELECT count(*)::int AS n FROM enrollments WHERE student_id = $1 AND halaqa_id = $2 AND to_date IS NULL`, [r.body.student_id, H1])).rows[0].n).toBe(1);
    const after = await list('?status=waiting');
    expect(after[0]!.rank).toBe(1); // the next child moves up
    await http().post(`/waiting-list/${first.id}/accept`).set(as(adminA, A)).send({}).expect(409);
  });

  it('keeps everything undone when the halaqa is full', async () => {
    const next = (await list('?status=waiting'))[0]!;
    const before = (await admin.query(`SELECT count(*)::int AS n FROM students WHERE school_id = $1`, [A])).rows[0].n;
    await http().post(`/waiting-list/${next.id}/accept`).set(as(adminA, A)).send({ halaqa_id: H1 }).expect(409);
    expect((await admin.query(`SELECT count(*)::int AS n FROM students WHERE school_id = $1`, [A])).rows[0].n).toBe(before);
    expect((await list('?status=waiting'))[0]!.id).toBe(next.id);
    // Without a halaqa the child is registered and can be placed later.
    await http().post(`/waiting-list/${next.id}/accept`).set(as(adminA, A)).send({}).expect(201);
  });

  it('keeps rejected and withdrawn requests in the record with their status (scenario 3)', async () => {
    const x = (await add({ student_name: 'Rejected Child' }).expect(201)).body;
    const y = (await add({ student_name: 'Withdrawn Child' }).expect(201)).body;
    await http().post(`/waiting-list/${x.id}/reject`).set(as(adminA, A)).send({ reason: 'لا مقاعد' }).expect(201).expect((r) => expect(r.body.status).toBe('rejected'));
    await http().post(`/waiting-list/${y.id}/withdraw`).set(as(adminA, A)).send({}).expect(201).expect((r) => expect(r.body.status).toBe('withdrawn'));
    const all = await list();
    expect(all.find((r) => r.id === x.id)).toMatchObject({ status: 'rejected', rank: null });
    expect(all.find((r) => r.id === y.id)).toMatchObject({ status: 'withdrawn', rank: null });
    await http().post(`/waiting-list/${x.id}/withdraw`).set(as(adminA, A)).send({}).expect(409);
    await http().get('/waiting-list?status=bogus').set(as(adminA, A)).expect(422);
  });

  it('isolates schools', async () => {
    const mine = (await add({ student_name: 'School A Only' }).expect(201)).body;
    expect((await list('', adminB, B)).map((r) => r.id)).not.toContain(mine.id);
    await http().post(`/waiting-list/${mine.id}/accept`).set(as(adminB, B)).send({}).expect(404);
    await http().post(`/waiting-list/${mine.id}/accept`).set(as(adminA, A)).send({ halaqa_id: '11111111-1111-4111-8111-111111111111' }).expect(404);
  });
});
