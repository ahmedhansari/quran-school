import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';

process.env.MIN_SUPPORTED_APP_VERSION = '1.0.0';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A = '', adminA = '', teacherId = '', teacherPhone = '', otherId = '';

const http = () => request(app.getHttpServer());
const headers = (device: string) => ({ 'X-App-Version': '1.2.0', 'X-Device-Id': device });
const as = (token: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': A, 'X-App-Version': '1.2.0' });
const login = async (phone: string, device: string) =>
  (await http().post('/auth/login').set(headers(device)).send({ phone, password: PASSWORD }).expect(201)).body as { access_token: string; refresh_token: string };
const pull = (token: string, device: string) => http().get(`/sync/pull?device_id=${device}`).set({ ...as(token), ...headers(device) });
const revoke = (user: string, device: string, token = adminA) => http().post(`/members/${user}/devices/${device}/revoke`).set(as(token));

describe('withdrawing a device (T038, NFR-013)', () => {
  beforeAll(async () => {
    app = await createApp();
    const a = await seedSchool(admin, 'A');
    const b = await seedSchool(admin, 'B');
    A = a.id;
    schools.push(a.id, b.id);
    const boss = await seedUser(admin);
    const teacher = await seedUser(admin);
    const other = await seedUser(admin);
    users.push(boss.id, teacher.id, other.id);
    await seedMembership(admin, boss.id, A, 'school_admin');
    await seedMembership(admin, teacher.id, A, 'teacher');
    await seedMembership(admin, other.id, b.id, 'teacher');
    teacherId = teacher.id;
    teacherPhone = teacher.phone;
    otherId = other.id;
    adminA = (await login(boss.phone, 'office')).access_token;
  });
  afterAll(async () => {
    await admin.query(`DELETE FROM revoked_devices WHERE user_id = ANY($1)`, [users]);
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
    delete process.env.MIN_SUPPORTED_APP_VERSION;
  });

  it('the revoked device can neither sync nor renew its session; others carry on', async () => {
    const lost = await login(teacherPhone, 'lost-phone');
    const kept = await login(teacherPhone, 'tablet');
    const list = (await http().get(`/members/${teacherId}/devices`).set(as(adminA)).expect(200)).body.items;
    expect(list.map((d: { device_id: string }) => d.device_id).sort()).toEqual(['lost-phone', 'tablet']);

    await revoke(teacherId, 'lost-phone').expect(201);
    expect((await pull(lost.access_token, 'lost-phone').expect(401)).body.error.code).toBe('DEVICE_REVOKED');
    const push = await http().post('/sync/push').set({ ...as(lost.access_token), ...headers('lost-phone') }).send({ device_id: 'lost-phone', app_version: '1.2.0', events: [{}] }).expect(401);
    expect(push.body.error.code).toBe('DEVICE_REVOKED');
    const refresh = await http().post('/auth/refresh').set(headers('lost-phone')).send({ refresh_token: lost.refresh_token }).expect(401);
    expect(refresh.body.error.code).toBe('DEVICE_REVOKED');
    await pull(kept.access_token, 'tablet').expect(200);
    await http().post('/auth/refresh').set(headers('tablet')).send({ refresh_token: kept.refresh_token }).expect(201);
  });

  it('signing in again with the password brings the device back', async () => {
    const again = await login(teacherPhone, 'lost-phone');
    await pull(again.access_token, 'lost-phone').expect(200);
  });

  it('only an admin, and only for members of the own school', async () => {
    const teacher = (await login(teacherPhone, 'tablet')).access_token;
    await revoke(teacherId, 'tablet', teacher).expect(403);
    await revoke(otherId, 'x').expect(404);
    await revoke(teacherId, 'never-seen').expect(404);
    await http().get(`/members/${otherId}/devices`).set(as(adminA)).expect(404);
  });
});
