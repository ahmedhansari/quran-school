import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedStudent, seedUser, uniquePhone } from '../helpers/app.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let school: { id: string };
let otherSchool: { id: string };
let adminToken: string;
let teacherToken: string;
let s1: string;
let s2: string;
let foreignStudent: string;

const http = () => request(app.getHttpServer());
const bearer = (t: string) => ({ Authorization: `Bearer ${t}` });
const tokenFor = async (phone: string) =>
  (await http().post('/auth/login').send({ phone, password: PASSWORD }).expect(201)).body.access_token as string;
const mkCode = (phone: string, studentIds: string[], token = adminToken) =>
  http().post('/link-codes').set(bearer(token)).set('X-School-Id', school.id).send({ guardian_phone: phone, student_ids: studentIds });

describe('guardian link codes (T032, T033)', () => {
  beforeAll(async () => {
    app = await createApp();
    school = await seedSchool(admin, 'Al-Farouq');
    otherSchool = await seedSchool(admin, 'Other');
    schools.push(school.id, otherSchool.id);
    const a = await seedUser(admin);
    const t = await seedUser(admin);
    users.push(a.id, t.id);
    await seedMembership(admin, a.id, school.id, 'school_admin');
    await seedMembership(admin, t.id, school.id, 'teacher');
    adminToken = await tokenFor(a.phone);
    teacherToken = await tokenFor(t.phone);
    s1 = await seedStudent(admin, school.id, 'Son One');
    s2 = await seedStudent(admin, school.id, 'Son Two');
    foreignStudent = await seedStudent(admin, otherSchool.id, 'Not Ours');
  });
  afterAll(async () => {
    await app.close();
    await cleanup(admin, { users, schools });
    await admin.end();
  });

  it('only a school admin can create a code (teacher gets 403, anonymous 401)', async () => {
    await mkCode('+218911110001', [s1], teacherToken).expect(403);
    await http().post('/link-codes').set('X-School-Id', school.id).send({}).expect(401);
  });

  it('creates a single-use code valid for 30 days and never stores it in clear', async () => {
    const r = await mkCode('0911110002', [s1, s2]).expect(201);
    expect(r.body.code).toMatch(/^[A-Z0-9]{4}-[A-Z0-9]{4}$/);
    const days = (new Date(r.body.expires_at).getTime() - Date.now()) / 86_400_000;
    expect(days).toBeGreaterThan(29.9);
    expect(days).toBeLessThanOrEqual(30);
    const { rows } = await admin.query(`SELECT code_hash, guardian_phone FROM link_codes WHERE school_id = $1 AND guardian_phone = '+218911110002'`, [school.id]);
    expect(rows).toHaveLength(1);
    expect(rows[0].code_hash).not.toContain(r.body.code);
  });

  it('refuses students that belong to another school (404, no hint)', async () => {
    await mkCode('+218911110003', [foreignStudent]).expect(404);
  });

  it('redeems a code: creates the guardian account and links the children', async () => {
    const phone = uniquePhone();
    const code = (await mkCode(phone, [s1, s2]).expect(201)).body.code;
    const r = await http().post('/auth/link-code/redeem').send({ code, phone, password: 'new-password-1', display_name: 'Abu Ali' }).expect(201);
    users.push(r.body.user.id);
    expect(r.body.access_token).toEqual(expect.any(String));
    expect(r.body.memberships).toEqual([{ school_id: school.id, school_name: 'Al-Farouq', role: 'guardian' }]);
    const { rows } = await admin.query(`SELECT student_id FROM guardian_links WHERE guardian_user_id = $1 ORDER BY student_id`, [r.body.user.id]);
    expect(rows.map((x) => x.student_id).sort((a, b) => a.localeCompare(b))).toEqual([s1, s2].sort((a, b) => a.localeCompare(b)));
  });

  it('a used code cannot be used again', async () => {
    const phone = uniquePhone();
    const code = (await mkCode(phone, [s1]).expect(201)).body.code;
    const body = { code, phone, password: 'new-password-1', display_name: 'Test Guardian' };
    const first = await http().post('/auth/link-code/redeem').send(body).expect(201);
    users.push(first.body.user.id);
    const again = await http().post('/auth/link-code/redeem').send(body).expect(404);
    expect(again.body.error.code).toBe('INVALID_LINK_CODE');
  });

  it('an expired code is rejected like an unknown one', async () => {
    const phone = uniquePhone();
    const code = (await mkCode(phone, [s1]).expect(201)).body.code;
    await admin.query(`UPDATE link_codes SET expires_at = now() - interval '1 minute' WHERE guardian_phone = $1`, [phone]);
    const r = await http().post('/auth/link-code/redeem').send({ code, phone, password: 'new-password-1', display_name: 'Test Guardian' }).expect(404);
    expect(r.body.error.code).toBe('INVALID_LINK_CODE');
    await http().post('/auth/link-code/redeem').send({ code: 'ZZZZ-ZZZZ', phone, password: 'new-password-1', display_name: 'Test Guardian' }).expect(404);
  });

  it('the phone must match the one the school registered', async () => {
    const code = (await mkCode(uniquePhone(), [s1]).expect(201)).body.code;
    await http().post('/auth/link-code/redeem').send({ code, phone: '+218955555555', password: 'new-password-1', display_name: 'Test Guardian' }).expect(404);
  });

  it('an existing user links with their current password and keeps one account', async () => {
    const existing = await seedUser(admin, { name: 'Already Here' });
    users.push(existing.id);
    const code = (await mkCode(existing.phone, [s2]).expect(201)).body.code;
    await http().post('/auth/link-code/redeem').send({ code, phone: existing.phone, password: 'wrong-password-1', display_name: 'Test Guardian' }).expect(401);
    const ok = await http().post('/auth/link-code/redeem').send({ code, phone: existing.phone, password: PASSWORD, display_name: 'Test Guardian' }).expect(201);
    expect(ok.body.user.id).toBe(existing.id);
    const { rows } = await admin.query(`SELECT count(*)::int AS n FROM users WHERE phone = $1`, [existing.phone]);
    expect(rows[0].n).toBe(1);
  });
});
