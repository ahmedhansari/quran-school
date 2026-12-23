import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedStudent, seedUser, uniquePhone } from '../helpers/app.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A: { id: string };
let B: { id: string };
let adminA: string;
let adminB: string;
let teacherA: string;

const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school });
const tokenFor = async (phone: string) => (await http().post('/auth/login').send({ phone, password: PASSWORD }).expect(201)).body.access_token as string;
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  return { ...u, token: await tokenFor(u.phone) };
}
async function trackByPhone(phone: string) {
  const { rows } = await admin.query(`SELECT id FROM users WHERE phone = $1`, [phone]);
  users.push(rows[0].id);
  return rows[0].id as string;
}

describe('staff, guardians and photo consent (T071, T073)', () => {
  beforeAll(async () => {
    app = await createApp();
    A = await seedSchool(admin, 'A');
    B = await seedSchool(admin, 'B');
    schools.push(A.id, B.id);
    adminA = (await member(A.id, 'school_admin')).token;
    adminB = (await member(B.id, 'school_admin')).token;
    teacherA = (await member(A.id, 'teacher')).token;
  });
  afterAll(async () => {
    await app.close();
    await cleanup(admin, { users, schools });
    await admin.end();
  });

  it('POST /staff: admin adds a teacher who gets a setup code and can then sign in', async () => {
    const phone = uniquePhone();
    await http().post('/staff').set(as(teacherA, A.id)).send({ phone, display_name: 'New Teacher', role: 'teacher' }).expect(403);
    const r = await http().post('/staff').set(as(adminA, A.id)).send({ phone, display_name: 'New Teacher', role: 'teacher' }).expect(201);
    await trackByPhone(phone);
    expect(r.body.role).toBe('teacher');
    expect(r.body.setup_code).toMatch(/^[A-Z0-9]{4}-[A-Z0-9]{4}$/);
    const s = await http().post('/auth/setup-code/redeem').send({ code: r.body.setup_code, phone, password: 'teacher-pass-1' }).expect(201);
    expect(s.body.memberships).toEqual([expect.objectContaining({ school_id: A.id, role: 'teacher' })]);
    await http().post('/staff').set(as(adminA, A.id)).send({ phone, display_name: 'New Teacher', role: 'teacher' }).expect(409);
  });

  it('POST /staff: only teacher and supervisor roles; an existing account is added without a reset', async () => {
    const p = uniquePhone();
    await http().post('/staff').set(as(adminA, A.id)).send({ phone: p, display_name: 'Boss Person', role: 'school_admin' }).expect(422);
    await http().post('/staff').set(as(adminA, A.id)).send({ phone: p, display_name: 'Boss Person', role: 'guardian' }).expect(422);
    const existing = await member(B.id, 'teacher');
    const r = await http().post('/staff').set(as(adminA, A.id)).send({ phone: existing.phone, display_name: 'Whatever', role: 'supervisor' }).expect(201);
    expect(r.body.setup_code).toBeNull();
    await http().post('/auth/login').send({ phone: existing.phone, password: PASSWORD }).expect(201);
  });

  it('GET /staff: the admin sees this school\'s teachers and supervisors with their halaqat, nobody else\'s', async () => {
    const t = await member(A.id, 'teacher');
    const other = await member(B.id, 'teacher');
    const h = (await http().post('/halaqat').set(as(adminA, A.id)).send({ name: 'Staff list halaqa' }).expect(201)).body;
    await http().post(`/halaqat/${h.id}/teachers`).set(as(adminA, A.id)).send({ user_id: t.id, is_primary: true }).expect(201);
    await http().get('/staff').set(as(teacherA, A.id)).expect(403);
    const { items } = (await http().get('/staff').set(as(adminA, A.id)).expect(200)).body;
    expect(items.find((x: { user_id: string }) => x.user_id === t.id)).toMatchObject({ role: 'teacher', phone: t.phone, halaqa_ids: [h.id] });
    expect(items.map((x: { user_id: string }) => x.user_id)).not.toContain(other.id);
    expect(items.every((x: { role: string }) => x.role === 'teacher' || x.role === 'supervisor')).toBe(true);
  });

  it('GET /students carries the current enrolment so it can be ended', async () => {
    const sid = await seedStudent(admin, A.id, 'Enrolled Kid');
    const h = (await http().post('/halaqat').set(as(adminA, A.id)).send({ name: 'Enrolment halaqa' }).expect(201)).body;
    const e = (await http().post(`/halaqat/${h.id}/enrollments`).set(as(adminA, A.id)).send({ student_id: sid }).expect(201)).body;
    const find = async () => (await http().get('/students?q=Enrolled Kid').set(as(adminA, A.id)).expect(200)).body.items[0];
    expect((await find()).enrollments).toEqual([{ id: e.id, halaqa_id: h.id }]);
    await http().post(`/enrollments/${e.id}/end`).set(as(adminA, A.id)).expect(201);
    expect((await find()).enrollments).toEqual([]);
  });

  it('POST /students/:id/guardians links a guardian (new account gets a setup code)', async () => {
    const sid = await seedStudent(admin, A.id, 'Linked Kid');
    const phone = uniquePhone();
    await http().post(`/students/${sid}/guardians`).set(as(teacherA, A.id)).send({ phone, display_name: 'Parent One', relation: 'father' }).expect(403);
    const r = await http().post(`/students/${sid}/guardians`).set(as(adminA, A.id)).send({ phone, display_name: 'Parent One', relation: 'father' }).expect(201);
    const uid = await trackByPhone(phone);
    expect(r.body.setup_code).toMatch(/^[A-Z0-9]{4}-[A-Z0-9]{4}$/);
    const { rows } = await admin.query(`SELECT relation FROM guardian_links WHERE guardian_user_id = $1 AND student_id = $2`, [uid, sid]);
    expect(rows[0].relation).toBe('father');
    const m = await admin.query(`SELECT role FROM memberships WHERE user_id = $1 AND school_id = $2`, [uid, A.id]);
    expect(m.rows.map((x) => x.role)).toEqual(['guardian']);
    await http().post(`/students/${sid}/guardians`).set(as(adminA, A.id)).send({ phone, display_name: 'Parent One', relation: 'father' }).expect(409);
    // another school's admin cannot link to this student
    await http().post(`/students/${sid}/guardians`).set(as(adminB, B.id)).send({ phone: uniquePhone(), display_name: 'Intruder', relation: 'other' }).expect(404);
  });

  it('one guardian can have children in two schools; the second link adds no password reset', async () => {
    const phone = uniquePhone();
    const s1 = await seedStudent(admin, A.id, 'Kid In A');
    const s2 = await seedStudent(admin, B.id, 'Kid In B');
    const first = await http().post(`/students/${s1}/guardians`).set(as(adminA, A.id)).send({ phone, display_name: 'Two Schools', relation: 'mother' }).expect(201);
    await trackByPhone(phone);
    expect(first.body.setup_code).not.toBeNull();
    const second = await http().post(`/students/${s2}/guardians`).set(as(adminB, B.id)).send({ phone, display_name: 'Two Schools', relation: 'mother' }).expect(201);
    expect(second.body.setup_code).toBeNull();
  });

  it('photos stay locked until a linked guardian consents, and consent can be withdrawn', async () => {
    const sid = await seedStudent(admin, A.id, 'Photo Kid');
    await admin.query(`UPDATE students SET photo_key = 'photos/kid.jpg' WHERE id = $1`, [sid]);
    const g = await member(A.id, 'guardian');
    const stranger = await member(A.id, 'guardian'); // guardian of someone else
    await admin.query(`INSERT INTO guardian_links (guardian_user_id, student_id, school_id) VALUES ($1,$2,$3)`, [g.id, sid, A.id]);

    const listPhoto = async () => {
      const r = await http().get('/students?q=Photo Kid').set(as(adminA, A.id)).expect(200);
      return r.body.items.find((s: { id: string }) => s.id === sid);
    };
    expect((await listPhoto()).photo_key).toBeNull();
    expect((await listPhoto()).photo_consent).toBe(false);

    await http().put(`/students/${sid}/photo-consent`).set(as(adminA, A.id)).send({ consent: true }).expect(403);
    await http().put(`/students/${sid}/photo-consent`).set(as(stranger.token, A.id)).send({ consent: true }).expect(404);
    await http().put(`/students/${sid}/photo-consent`).set(as(g.token, B.id)).send({ consent: true }).expect(404);
    await http().put(`/students/${sid}/photo-consent`).set(as(g.token, A.id)).send({ consent: true }).expect(200);
    expect((await listPhoto()).photo_key).toBe('photos/kid.jpg');

    await http().put(`/students/${sid}/photo-consent`).set(as(g.token, A.id)).send({ consent: false }).expect(200);
    expect((await listPhoto()).photo_key).toBeNull();
    const log = await admin.query(`SELECT count(*)::int AS n FROM audit_log WHERE actor_user_id = $1 AND action = 'student.photo_consent'`, [g.id]);
    expect(log.rows[0].n).toBe(2);
  });
});
