import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let school: { id: string };
let otherSchool: { id: string };
let adminToken: string;
let teacherToken: string;

const http = () => request(app.getHttpServer());
const bearer = (t: string) => ({ Authorization: `Bearer ${t}` });
const loginRes = (phone: string, password: string) => http().post('/auth/login').send({ phone, password });
const tokenFor = async (phone: string) => (await loginRes(phone, PASSWORD).expect(201)).body.access_token as string;
const issue = (userId: string, token = adminToken, schoolId = school.id) =>
  http().post(`/members/${userId}/setup-code`).set(bearer(token)).set('X-School-Id', schoolId);

async function newMember(role = 'teacher', inSchool = school.id) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, inSchool, role);
  return u;
}

describe('setup codes: first login and password reset (T039)', () => {
  beforeAll(async () => {
    app = await createApp();
    school = await seedSchool(admin, 'Al-Tawheed');
    otherSchool = await seedSchool(admin, 'Other');
    schools.push(school.id, otherSchool.id);
    const a = await seedUser(admin);
    const t = await seedUser(admin);
    users.push(a.id, t.id);
    await seedMembership(admin, a.id, school.id, 'school_admin');
    await seedMembership(admin, t.id, school.id, 'teacher');
    adminToken = await tokenFor(a.phone);
    teacherToken = await tokenFor(t.phone);
  });
  afterAll(async () => {
    await app.close();
    await cleanup(admin, { users, schools });
    await admin.end();
  });

  it('only a school admin can issue a code', async () => {
    const target = await newMember();
    await issue(target.id, teacherToken).expect(403);
    await http().post(`/members/${target.id}/setup-code`).set('X-School-Id', school.id).expect(401);
  });

  it('cannot issue for someone who is not a member of this school (404)', async () => {
    const stranger = await newMember('teacher', otherSchool.id);
    await issue(stranger.id).expect(404);
  });

  it('issues a single-use 7-day code stored only as a hash', async () => {
    const target = await newMember();
    const r = await issue(target.id).expect(201);
    expect(r.body.code).toMatch(/^[A-Z0-9]{4}-[A-Z0-9]{4}$/);
    const days = (new Date(r.body.expires_at).getTime() - Date.now()) / 86_400_000;
    expect(days).toBeGreaterThan(6.9);
    expect(days).toBeLessThanOrEqual(7);
    const { rows } = await admin.query(`SELECT code_hash FROM setup_codes WHERE user_id = $1`, [target.id]);
    expect(rows).toHaveLength(1);
    expect(rows[0].code_hash).not.toContain(r.body.code);
  });

  it('redeeming sets the new password, ends old sessions and signs the user in', async () => {
    const target = await newMember();
    const old = (await loginRes(target.phone, PASSWORD).expect(201)).body;
    const { code } = (await issue(target.id).expect(201)).body;

    const r = await http().post('/auth/setup-code/redeem').send({ code, phone: target.phone, password: 'brand-new-pass-1' }).expect(201);
    expect(r.body.user.id).toBe(target.id);
    expect(r.body.access_token).toEqual(expect.any(String));

    await loginRes(target.phone, PASSWORD).expect(401);
    await loginRes(target.phone, 'brand-new-pass-1').expect(201);
    await http().post('/auth/refresh').send({ refresh_token: old.refresh_token }).expect(401);
  });

  it('a used code cannot be used again', async () => {
    const target = await newMember();
    const { code } = (await issue(target.id).expect(201)).body;
    const body = { code, phone: target.phone, password: 'brand-new-pass-1' };
    await http().post('/auth/setup-code/redeem').send(body).expect(201);
    const again = await http().post('/auth/setup-code/redeem').send({ ...body, password: 'another-pass-22' }).expect(404);
    expect(again.body.error.code).toBe('INVALID_SETUP_CODE');
  });

  it('expired, unknown and wrong-phone codes all answer the same 404', async () => {
    const target = await newMember();
    const other = await newMember();
    const { code } = (await issue(target.id).expect(201)).body;
    const pw = 'brand-new-pass-1';
    await http().post('/auth/setup-code/redeem').send({ code, phone: other.phone, password: pw }).expect(404);
    await http().post('/auth/setup-code/redeem').send({ code: 'ZZZZ-ZZZZ', phone: target.phone, password: pw }).expect(404);
    await admin.query(`UPDATE setup_codes SET expires_at = now() - interval '1 minute' WHERE user_id = $1`, [target.id]);
    await http().post('/auth/setup-code/redeem').send({ code, phone: target.phone, password: pw }).expect(404);
    // the password never changed
    await loginRes(target.phone, PASSWORD).expect(201);
  });

  it('rejects weak passwords with 422 and keeps the code usable', async () => {
    const target = await newMember();
    const { code } = (await issue(target.id).expect(201)).body;
    await http().post('/auth/setup-code/redeem').send({ code, phone: target.phone, password: 'short' }).expect(422);
    await http().post('/auth/setup-code/redeem').send({ code, phone: target.phone, password: 'long-enough-1' }).expect(201);
  });

  it('issuing a new code revokes the previous unused one', async () => {
    const target = await newMember();
    const first = (await issue(target.id).expect(201)).body.code;
    const second = (await issue(target.id).expect(201)).body.code;
    await http().post('/auth/setup-code/redeem').send({ code: first, phone: target.phone, password: 'long-enough-1' }).expect(404);
    await http().post('/auth/setup-code/redeem').send({ code: second, phone: target.phone, password: 'long-enough-1' }).expect(201);
  });
});
