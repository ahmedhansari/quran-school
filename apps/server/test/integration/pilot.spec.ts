import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedStudent, seedUser } from '../helpers/app.js';
import { uuidv7 } from '../helpers/uuid7.js';
import { addDays, localTime } from '../../src/modules/notifications/local-time.js';

process.env.MIN_SUPPORTED_APP_VERSION = '1.0.0';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A = '', teacher = '', boss = '', platform = '', H1 = '';
// Sync statistics are keyed by the UTC day, so the test uses it too (the Tripoli date differs from it late in the evening UTC).
const today = new Date().toISOString().slice(0, 10);
const http = () => request(app.getHttpServer());
const as = (token: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': A, 'X-App-Version': '1.2.0' });
async function login(userId: string, phone: string) {
  users.push(userId);
  return (await http().post('/auth/login').set('X-App-Version', '1.2.0').send({ phone, password: PASSWORD }).expect(201)).body.access_token as string;
}
const push = (events: object[]) => http().post('/sync/push').set(as(teacher)).send({ device_id: 'p', app_version: '1.2.0', events });

describe('field pilot readiness (T270, T271, T272)', () => {
  beforeAll(async () => {
    app = await createApp();
    A = (await seedSchool(admin, 'Pilot')).id;
    schools.push(A);
    const t = await seedUser(admin);
    await seedMembership(admin, t.id, A, 'teacher');
    teacher = await login(t.id, t.phone);
    const b = await seedUser(admin);
    await seedMembership(admin, b.id, A, 'school_admin');
    boss = await login(b.id, b.phone);
    const p = await seedUser(admin);
    await admin.query(`UPDATE users SET is_platform_admin = true WHERE id = $1`, [p.id]);
    platform = await login(p.id, p.phone);
    const post = async (path: string, body: object) => (await http().post(path).set(as(boss)).send(body).expect(201)).body;
    H1 = (await post('/halaqat', { name: 'H1' })).id;
    await post('/halaqat', { name: 'H2' });
    await post(`/halaqat/${H1}/teachers`, { user_id: t.id });
  });
  afterAll(async () => {
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
    delete process.env.MIN_SUPPORTED_APP_VERSION;
  });

  it('counts the halaqat that recorded and the share of refused records', async () => {
    const student = await seedStudent(admin, A);
    await admin.query(`INSERT INTO enrollments (id, school_id, student_id, halaqa_id, from_date) VALUES (gen_random_uuid(),$1,$2,$3,'2026-01-01')`, [A, student, H1]);
    const mark = (s: string) => ({
      entity: 'attendance', schema_version: 1,
      data: { id: uuidv7(), student_id: s, halaqa_id: H1, session_date: today, session_slot: 1, status: 'present', recorded_at: new Date().toISOString() },
    });
    await push([mark(student), mark(uuidv7())]).expect(201);
    const { body } = await http().get(`/platform/pilot?date=${today}`).set({ Authorization: `Bearer ${platform}`, 'X-App-Version': '1.2.0' }).expect(200);
    expect(body.schools.find((s: { school_id: string }) => s.school_id === A)).toMatchObject({
      halaqat: 2, halaqat_recorded: 1, events: 2, rejected: 1, failure_rate: 0.5,
    });
    await http().get(`/platform/pilot?date=${addDays(today, -1)}`).set({ Authorization: `Bearer ${boss}`, 'X-App-Version': '1.2.0' }).expect(403);
  });

  it('sync is open only to schools where the daily record is switched on', async () => {
    await admin.query(`UPDATE feature_flags SET enabled = false WHERE school_id = $1`, [A]);
    expect((await push([{}]).expect(403)).body.error.code).toBe('FEATURE_DISABLED');
    expect((await http().get('/sync/pull').set(as(teacher)).expect(403)).body.error.code).toBe('FEATURE_DISABLED');
    await admin.query(`UPDATE feature_flags SET enabled = true WHERE school_id = $1`, [A]);
    await http().get('/sync/pull').set(as(teacher)).expect(200);
  });
});
