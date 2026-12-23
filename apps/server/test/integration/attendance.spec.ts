import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';
import { uuidv7 } from '../helpers/uuid7.js';

process.env.MIN_SUPPORTED_APP_VERSION = '1.0.0';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A = '', B = '';
let adminA = '', teacher1 = '', teacher2 = '', guardianA = '', supervisorA = '', adminB = '';
let H1 = '', halaqaB = '', S1 = '', S2 = '', S3 = '';

const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school, 'X-App-Version': '1.2.0' });
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  const token = (await http().post('/auth/login').set('X-App-Version', '1.2.0').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token as string;
  return { id: u.id, token };
}

const DAY = '2026-12-20';
const mark = (student: string, slot: number, status: string, time: string) => ({
  entity: 'attendance', schema_version: 1,
  data: { id: uuidv7(), student_id: student, halaqa_id: H1, session_date: DAY, session_slot: slot, status, recorded_at: `${DAY}T${time}Z` },
});
const push = (events: object[]) =>
  http().post('/sync/push').set(as(teacher1, A)).send({ device_id: 'dev-1', app_version: '1.2.0', events }).expect(201);
const get = (token: string, school = A, halaqa = H1, date = DAY) =>
  http().get(`/halaqat/${halaqa}/attendance?date=${date}`).set(as(token, school));

describe('attendance (T240, T241)', () => {
  beforeAll(async () => {
    app = await createApp();
    for (const name of ['A', 'B']) {
      const s = await seedSchool(admin, name);
      schools.push(s.id);
      if (name === 'A') A = s.id; else B = s.id;
    }
    adminA = (await member(A, 'school_admin')).token;
    adminB = (await member(B, 'school_admin')).token;
    const t1 = await member(A, 'teacher');
    teacher1 = t1.token;
    teacher2 = (await member(A, 'teacher')).token;
    guardianA = (await member(A, 'guardian')).token;
    supervisorA = (await member(A, 'supervisor')).token;
    const post = async (path: string, body: object, token = adminA, school = A) => (await http().post(path).set(as(token, school)).send(body).expect(201)).body;
    H1 = (await post('/halaqat', { name: 'Halaqa 1' })).id;
    halaqaB = (await post('/halaqat', { name: 'Halaqa B' }, adminB, B)).id;
    await post(`/halaqat/${H1}/teachers`, { user_id: t1.id });
    for (const name of ['One', 'Two', 'Three']) {
      const id = (await post('/students', { full_name: `Student ${name}`, gender: 'm' })).id as string;
      await post(`/halaqat/${H1}/enrollments`, { student_id: id });
      if (name === 'One') S1 = id; else if (name === 'Two') S2 = id; else S3 = id;
    }
    const res = await push([
      // Two sessions in one day: absent in the first, present in the second.
      mark(S1, 1, 'absent', '07:00:00'),
      mark(S1, 2, 'present', '15:00:00'),
      // The latest recorded_at wins, whatever the arrival order.
      mark(S2, 1, 'late', '07:10:00'),
      mark(S2, 1, 'absent', '07:05:00'),
      mark(S3, 1, 'excused', '07:00:00'),
    ]);
    expect(res.body.results.map((r: { status: string }) => r.status)).toEqual(Array(5).fill('accepted'));
  });
  afterAll(async () => {
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
    delete process.env.MIN_SUPPORTED_APP_VERSION;
  });

  it('shows the latest status per student and session, and the rate by sessions', async () => {
    const { body } = await get(teacher1).expect(200);
    const rows = body.records.map((r: { student_id: string; session_slot: number; status: string }) => `${r.student_id}:${r.session_slot}:${r.status}`);
    expect(rows.sort()).toEqual([`${S1}:1:absent`, `${S1}:2:present`, `${S2}:1:late`, `${S3}:1:excused`].sort());
    // present + late over present + late + absent; an excused session counts neither way.
    expect(body.rate).toBeCloseTo(2 / 3, 3);
  });

  it('a day with nothing recorded has no rate', async () => {
    const { body } = await get(adminA, A, H1, '2026-12-19').expect(200);
    expect(body).toEqual({ date: '2026-12-19', records: [], rate: null });
  });

  it('admins read it; a supervisor needs a grant; guardians may not', async () => {
    await get(adminA).expect(200);
    await get(supervisorA).expect(404);
    await get(guardianA).expect(403);
  });

  it('another halaqa or another school is 404', async () => {
    await get(teacher2).expect(404);
    await get(adminA, A, halaqaB).expect(404);
    await get(adminA, A, uuidv7()).expect(404);
  });

  it('rejects a bad date', async () => {
    for (const date of ['', 'today', '2026-13-01']) await get(adminA, A, H1, date).expect(422);
  });
});
