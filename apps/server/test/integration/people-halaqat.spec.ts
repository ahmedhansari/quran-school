import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A: { id: string };
let B: { id: string };
let adminA: string;
let teacherA: { id: string; token: string };
let teacherA2: { id: string; token: string };
let adminB: string;

const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school });
const tokenFor = async (phone: string) => (await http().post('/auth/login').send({ phone, password: PASSWORD }).expect(201)).body.access_token as string;

async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  return { id: u.id, token: await tokenFor(u.phone) };
}
const newStudent = async (school = A.id, token = adminA, name = 'Student Name') =>
  (await http().post('/students').set(as(token, school)).send({ full_name: name, gender: 'm' }).expect(201)).body.id as string;
const newHalaqa = async (name = 'Halaqa 1', school = A.id, token = adminA) =>
  (await http().post('/halaqat').set(as(token, school)).send({ name }).expect(201)).body.id as string;

describe('people, sections and halaqat (T070, T071, T076)', () => {
  beforeAll(async () => {
    app = await createApp();
    A = await seedSchool(admin, 'A');
    B = await seedSchool(admin, 'B');
    schools.push(A.id, B.id);
    adminA = (await member(A.id, 'school_admin')).token;
    adminB = (await member(B.id, 'school_admin')).token;
    teacherA = await member(A.id, 'teacher');
    teacherA2 = await member(A.id, 'teacher');
  });
  afterAll(async () => {
    await app.close();
    await cleanup(admin, { users, schools });
    await admin.end();
  });

  it('a halaqa keeps its weekly sessions, and nonsense times are refused', async () => {
    const id = await newHalaqa('Scheduled');
    const schedule = [{ day: 1, slot: 1, start_time: '05:30' }, { day: 1, slot: 2, start_time: '16:00' }];
    const r = await http().patch(`/halaqat/${id}`).set(as(adminA, A.id)).send({ schedule }).expect(200);
    expect(r.body.schedule).toEqual(schedule);
    for (const bad of [[{ day: 8, slot: 1, start_time: '05:30' }], [{ day: 1, slot: 3, start_time: '05:30' }], [{ day: 1, slot: 1, start_time: '25:00' }]]) {
      await http().patch(`/halaqat/${id}`).set(as(adminA, A.id)).send({ schedule: bad }).expect(422);
    }
    await http().patch(`/halaqat/${id}`).set(as(adminA, A.id)).send({ schedule: [schedule[0], schedule[0]] }).expect(422);
  });

  it('sections: admin creates and lists, others cannot', async () => {
    await http().post('/sections').set(as(teacherA.token, A.id)).send({ name: 'Girls', gender: 'f' }).expect(403);
    const s = await http().post('/sections').set(as(adminA, A.id)).send({ name: 'Girls', gender: 'f', location: 'Hall 2' }).expect(201);
    expect(s.body).toMatchObject({ name: 'Girls', gender: 'f' });
    const list = await http().get('/sections').set(as(adminA, A.id)).expect(200);
    expect(list.body.map((x: { id: string }) => x.id)).toContain(s.body.id);
    const other = await http().get('/sections').set(as(adminB, B.id)).expect(200);
    expect(other.body).toEqual([]);
    await http().post('/sections').set(as(adminA, A.id)).send({ name: 'X', gender: 'z' }).expect(422);
  });

  it('students: admin CRUD, search and paging, teacher cannot create', async () => {
    await http().post('/students').set(as(teacherA.token, A.id)).send({ full_name: 'Nope', gender: 'm' }).expect(403);
    const id = await newStudent(A.id, adminA, 'Omar Search Test');
    await newStudent(A.id, adminA, 'Other Kid');
    const found = await http().get('/students?q=Search').set(as(adminA, A.id)).expect(200);
    expect(found.body.items.map((s: { id: string }) => s.id)).toEqual([id]);
    expect(found.body.total).toBe(1);
    const page = await http().get('/students?page=1&page_size=1').set(as(adminA, A.id)).expect(200);
    expect(page.body.items).toHaveLength(1);
    expect(page.body.total).toBeGreaterThanOrEqual(2);

    const up = await http().patch(`/students/${id}`).set(as(adminA, A.id)).send({ full_name: 'Omar Renamed', status: 'graduated' }).expect(200);
    expect(up.body).toMatchObject({ full_name: 'Omar Renamed', status: 'graduated' });
    expect(up.body.photo_consent).toBe(false);
  });

  it('another school never sees or touches these records (404)', async () => {
    const sid = await newStudent();
    const hid = await newHalaqa('Mine');
    const secOther = (await http().post('/sections').set(as(adminB, B.id)).send({ name: 'Boys B', gender: 'm' }).expect(201)).body.id;
    await http().patch(`/students/${sid}`).set(as(adminB, B.id)).send({ full_name: 'Hacked' }).expect(404);
    await http().patch(`/halaqat/${hid}`).set(as(adminB, B.id)).send({ name: 'Hacked' }).expect(404);
    await http().post(`/halaqat/${hid}/enrollments`).set(as(adminB, B.id)).send({ student_id: sid }).expect(404);
    const list = await http().get('/students').set(as(adminB, B.id)).expect(200);
    expect(JSON.stringify(list.body)).not.toContain(sid);
    // not a member of A at all
    await http().get('/halaqat').set(as(adminB, A.id)).expect(404);
    // a foreign section cannot be attached
    await http().post('/halaqat').set(as(adminA, A.id)).send({ name: 'Bad', section_id: secOther }).expect(404);
    // a foreign student cannot be enrolled in my halaqa
    const foreign = await newStudent(B.id, adminB);
    await http().post(`/halaqat/${hid}/enrollments`).set(as(adminA, A.id)).send({ student_id: foreign }).expect(404);
  });

  it('halaqat: admin creates with a primary teacher; a teacher sees only own halaqat and their students', async () => {
    const mine = await newHalaqa('Teacher One Halaqa');
    const theirs = await newHalaqa('Teacher Two Halaqa');
    await http().post(`/halaqat/${mine}/teachers`).set(as(adminA, A.id)).send({ user_id: teacherA.id, is_primary: true }).expect(201);
    await http().post(`/halaqat/${theirs}/teachers`).set(as(adminA, A.id)).send({ user_id: teacherA2.id, is_primary: true }).expect(201);
    // a guardian-less random user cannot be a teacher
    await http().post(`/halaqat/${mine}/teachers`).set(as(adminA, A.id)).send({ user_id: randomUUID() }).expect(404);

    const s1 = await newStudent(A.id, adminA, 'Kid In Mine');
    const s2 = await newStudent(A.id, adminA, 'Kid In Theirs');
    await http().post(`/halaqat/${mine}/enrollments`).set(as(adminA, A.id)).send({ student_id: s1 }).expect(201);
    await http().post(`/halaqat/${theirs}/enrollments`).set(as(adminA, A.id)).send({ student_id: s2 }).expect(201);

    const hs = await http().get('/halaqat').set(as(teacherA.token, A.id)).expect(200);
    expect(hs.body.map((h: { id: string }) => h.id)).toEqual([mine]);
    const ss = await http().get('/students').set(as(teacherA.token, A.id)).expect(200);
    expect(ss.body.items.map((s: { id: string }) => s.id)).toEqual([s1]);
    const byHalaqa = await http().get(`/students?halaqa_id=${theirs}`).set(as(teacherA.token, A.id)).expect(200);
    expect(byHalaqa.body.items).toEqual([]);

    const all = await http().get('/halaqat').set(as(adminA, A.id)).expect(200);
    expect(all.body.map((h: { id: string }) => h.id)).toEqual(expect.arrayContaining([mine, theirs]));
    await http().patch(`/halaqat/${mine}`).set(as(teacherA.token, A.id)).send({ name: 'x' }).expect(403);
  });

  it('a halaqa holds at most 20 students (HALAQA_FULL); ending an enrollment frees a seat and keeps history', async () => {
    const h = await newHalaqa('Full One');
    const ids: string[] = [];
    for (let i = 0; i < 20; i++) ids.push(await newStudent(A.id, adminA, `Kid ${i}`));
    const enrolled: string[] = [];
    for (const id of ids) {
      enrolled.push((await http().post(`/halaqat/${h}/enrollments`).set(as(adminA, A.id)).send({ student_id: id }).expect(201)).body.id);
    }
    const extra = await newStudent(A.id, adminA, 'Kid 21');
    const full = await http().post(`/halaqat/${h}/enrollments`).set(as(adminA, A.id)).send({ student_id: extra }).expect(409);
    expect(full.body.error.code).toBe('HALAQA_FULL');
    // duplicate active enrollment is also refused
    const dup = await http().post(`/halaqat/${h}/enrollments`).set(as(adminA, A.id)).send({ student_id: ids[0] }).expect(409);
    expect(dup.body.error.code).toBe('ALREADY_ENROLLED');

    await http().post(`/enrollments/${enrolled[0]}/end`).set(as(adminA, A.id)).expect(201);
    await http().post(`/halaqat/${h}/enrollments`).set(as(adminA, A.id)).send({ student_id: extra }).expect(201);
    const { rows } = await admin.query(`SELECT to_date FROM enrollments WHERE id = $1`, [enrolled[0]]);
    expect(rows).toHaveLength(1); // history kept
    expect(rows[0].to_date).not.toBeNull();
    // a foreign school cannot end it
    await http().post(`/enrollments/${enrolled[1]}/end`).set(as(adminB, B.id)).expect(404);
  });

  it('the primary teacher may enrol and remove students in their own halaqa only', async () => {
    const mine = await newHalaqa('Primary Rights');
    const other = await newHalaqa('Not Mine');
    await http().post(`/halaqat/${mine}/teachers`).set(as(adminA, A.id)).send({ user_id: teacherA.id, is_primary: true }).expect(201);
    const s = await newStudent();
    const e = await http().post(`/halaqat/${mine}/enrollments`).set(as(teacherA.token, A.id)).send({ student_id: s }).expect(201);
    await http().post(`/halaqat/${other}/enrollments`).set(as(teacherA.token, A.id)).send({ student_id: s }).expect(403);
    await http().post(`/enrollments/${e.body.id}/end`).set(as(teacherA.token, A.id)).expect(201);
    await http().post(`/enrollments/${e.body.id}/end`).set(as(teacherA2.token, A.id)).expect(403);
  });
});
