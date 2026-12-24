import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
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
let adminA = '', teacher1 = '', guardianA = '', supervisorA = '', adminB = '';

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
describe('PUT /students/:studentId/plan (T225)', () => {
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
    teacher1 = t1.token; 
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

  const plan = { direction: 'backward', start_surah: 114, start_ayah: 1, daily_new_ayahs: 7, minor_review_pages: 3, major_review_juz: 0.5 };
  const put = (student: string, token: string, body: object = plan, school = A) =>
    http().put(`/students/${student}/plan`).set(as(token, school)).send(body);
  const stored = async (student: string) =>
    (await admin.query(`SELECT direction, start_surah, daily_new_ayahs, major_review_juz::float AS juz, minor_review_pages FROM memorization_plans WHERE student_id = $1`, [student])).rows[0];

  it('a teacher saves the plan of their student, and the next pull carries it', async () => {
    await put(S1, teacher1).expect(200);
    expect(await stored(S1)).toEqual({ direction: 'backward', start_surah: 114, daily_new_ayahs: 7, juz: 0.5, minor_review_pages: 3 });
    const res = await http().get('/sync/pull').set(as(teacher1, A)).expect(200);
    expect(res.body.changes.plans.find((p: { student_id: string }) => p.student_id === S1).daily_new_ayahs).toBe(7);
  });

  it('a new plan replaces the old one, clearing amounts that were not sent', async () => {
    await put(S1, adminA, { direction: 'forward', start_surah: 2, start_ayah: 1, daily_new_thumns: 1, minor_review_pages: 2, major_review_juz: 1 }).expect(200);
    expect(await stored(S1)).toMatchObject({ direction: 'forward', daily_new_ayahs: null, minor_review_pages: 2 });
  });

  it('another halaqa, another school or an unknown student is 404', async () => {
    await put(S2, teacher1).expect(404);
    await put(studentB, adminA).expect(404);
    await put(uuidv7(), adminA).expect(404);
  });

  it('guardians and supervisors may not write plans', async () => {
    await put(S1, guardianA).expect(403);
    await put(S1, supervisorA).expect(403);
  });

  it('the teacher sets the major review from half a hizb (4 thumns) upwards', async () => {
    await put(S1, teacher1, { ...plan, major_review_juz: 0, major_review_thumns: 40 }).expect(200);
    const row = (await admin.query(`SELECT major_review_thumns FROM memorization_plans WHERE student_id = $1`, [S1])).rows[0];
    expect(row.major_review_thumns).toBe(40);
    await put(S1, teacher1, { ...plan, major_review_thumns: 3 }).expect(422);
    await put(S1, teacher1, { ...plan, major_review_thumns: 481 }).expect(422);
  });

  it('rejects impossible values', async () => {
    for (const bad of [{ direction: 'up' }, { start_surah: 115 }, { start_ayah: 0 }, { start_surah: 1, start_ayah: 30 }, { daily_new_ayahs: 0 }, { minor_review_pages: -1 }, { major_review_juz: 31 }]) {
      const res = await put(S1, adminA, { ...plan, ...bad });
      expect(res.status, JSON.stringify(bad)).toBe(422);
    }
  });

  describe('read and remove (T225)', () => {
    const get = (student: string, token: string, school = A) => http().get(`/students/${student}/plan`).set(as(token, school));
    const del = (student: string, token: string, school = A) => http().delete(`/students/${student}/plan`).set(as(token, school));

    it('reads the plan; a teacher only for their own halaqa', async () => {
      await put(S1, adminA).expect(200);
      const res = await get(S1, teacher1).expect(200);
      expect(res.body).toMatchObject({ student_id: S1, direction: 'backward', start_surah: 114, major_review_juz: 0.5 });
      await get(S1, supervisorA).expect(200);
      await get(S2, teacher1).expect(404);
      await get(studentB, adminA).expect(404);
      await get(S1, guardianA).expect(403);
    });

    it('a student with no plan is 404', async () => {
      const lone = (await http().post('/students').set(as(adminA, A)).send({ full_name: 'No Plan', gender: 'f' }).expect(201)).body.id as string;
      await get(lone, adminA).expect(404);
      await del(lone, adminA).expect(404);
    });

    it('deleting removes the plan; other halaqa, school, supervisors and guardians are refused', async () => {
      await del(S2, teacher1).expect(404);
      await del(studentB, adminA).expect(404);
      await del(S1, supervisorA).expect(403);
      await del(S1, guardianA).expect(403);
      await del(S1, teacher1).expect(200);
      expect(await stored(S1)).toBeUndefined();
      await get(S1, adminA).expect(404);
    });
  });
});
