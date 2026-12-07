import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedStudent, seedUser, uniquePhone } from '../helpers/app.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
const orgs: string[] = [];
let platform: string;

const http = () => request(app.getHttpServer());
const bearer = (t: string) => ({ Authorization: `Bearer ${t}` });
const tokenFor = async (phone: string) => (await http().post('/auth/login').send({ phone, password: PASSWORD }).expect(201)).body.access_token as string;

async function userWithToken(role?: { school: string; role: string }) {
  const u = await seedUser(admin);
  users.push(u.id);
  if (role) await seedMembership(admin, u.id, role.school, role.role);
  return { ...u, token: await tokenFor(u.phone) };
}

describe('organizations and schools (T040)', () => {
  beforeAll(async () => {
    app = await createApp();
    await admin.query(`INSERT INTO mushaf_editions (code, riwayah, name) VALUES ('qalun','qalun','Qalun') ON CONFLICT (code) DO NOTHING`);
    const p = await seedUser(admin, { platformAdmin: true });
    users.push(p.id);
    platform = await tokenFor(p.phone);
  });
  afterAll(async () => {
    await app.close();
    await cleanup(admin, { users, schools, orgs });
    await admin.end();
  });

  it('only a platform admin can create organizations and schools', async () => {
    const nobody = await userWithToken();
    await http().post('/organizations').set(bearer(nobody.token)).send({ name: 'Awqaf' }).expect(403);
    await http().post('/schools').set(bearer(nobody.token)).send({ name: 'X', admin: { phone: uniquePhone(), display_name: 'Admin One' } }).expect(403);
    await http().post('/organizations').send({ name: 'Awqaf' }).expect(401);
  });

  it('creates a school with its top administrator, who gets a setup code', async () => {
    const org = (await http().post('/organizations').set(bearer(platform)).send({ name: 'Awqaf Tripoli' }).expect(201)).body;
    orgs.push(org.id);
    const phone = uniquePhone();
    const r = await http()
      .post('/schools')
      .set(bearer(platform))
      .send({ name: 'مدرسة التوحيد', organization_id: org.id, admin: { phone, display_name: 'Admin One' } })
      .expect(201);
    schools.push(r.body.school.id);
    expect(r.body.school.name).toBe('مدرسة التوحيد');
    expect(r.body.school.organization_id).toBe(org.id);
    expect(r.body.admin_setup_code).toMatch(/^[A-Z0-9]{4}-[A-Z0-9]{4}$/);

    const { rows } = await admin.query(`SELECT id FROM users WHERE phone = $1`, [phone]);
    users.push(rows[0].id);
    const s = await http().post('/auth/setup-code/redeem').send({ code: r.body.admin_setup_code, phone, password: 'first-password-1' }).expect(201);
    expect(s.body.memberships).toEqual([expect.objectContaining({ school_id: r.body.school.id, role: 'school_admin' })]);
  });

  it('an existing user becomes admin without any password reset', async () => {
    const existing = await userWithToken();
    const r = await http()
      .post('/schools')
      .set(bearer(platform))
      .send({ name: 'Al-Farouq', admin: { phone: existing.phone, display_name: 'Someone' } })
      .expect(201);
    schools.push(r.body.school.id);
    expect(r.body.admin_setup_code).toBeNull();
    await http().post('/auth/login').send({ phone: existing.phone, password: PASSWORD }).expect(201);
    const me = await http().get('/me').set(bearer(await tokenFor(existing.phone))).expect(200);
    expect(JSON.stringify(me.body)).toContain(r.body.school.id);
  });

  it('rejects an unknown mushaf edition and a bad organization', async () => {
    const a = { phone: uniquePhone(), display_name: 'Admin Two' };
    await http().post('/schools').set(bearer(platform)).send({ name: 'Zed School', mushaf_edition: 'nope', admin: a }).expect(422);
    await http().post('/schools').set(bearer(platform)).send({ name: 'Zed School', organization_id: randomUUID(), admin: a }).expect(404);
  });

  it('a school admin sees and edits only their own school', async () => {
    const a = await seedSchool(admin, 'A');
    const b = await seedSchool(admin, 'B');
    schools.push(a.id, b.id);
    const adminA = await userWithToken({ school: a.id, role: 'school_admin' });
    const teacherA = await userWithToken({ school: a.id, role: 'teacher' });

    const got = await http().get(`/schools/${a.id}`).set(bearer(teacherA.token)).expect(200);
    expect(got.body.name).toBe('A');
    await http().get(`/schools/${b.id}`).set(bearer(adminA.token)).expect(404);
    await http().patch(`/schools/${b.id}`).set(bearer(adminA.token)).send({ name: 'hacked' }).expect(404);
    await http().patch(`/schools/${a.id}`).set(bearer(teacherA.token)).send({ name: 'nope' }).expect(403);

    const up = await http().patch(`/schools/${a.id}`).set(bearer(adminA.token)).send({ name: 'A2', study_days: [0, 1, 2, 3, 4, 5] }).expect(200);
    expect(up.body.name).toBe('A2');
    expect(up.body.study_days).toEqual([0, 1, 2, 3, 4, 5]);
    await http().patch(`/schools/${a.id}`).set(bearer(adminA.token)).send({ study_days: [9] }).expect(422);
    const { rows } = await admin.query(`SELECT name FROM schools WHERE id = $1`, [b.id]);
    expect(rows[0].name).toBe('B');
  });

  it('the supervising organization sees only anonymous counts of its own schools', async () => {
    const org1 = (await http().post('/organizations').set(bearer(platform)).send({ name: 'Org 1' }).expect(201)).body;
    const org2 = (await http().post('/organizations').set(bearer(platform)).send({ name: 'Org 2' }).expect(201)).body;
    orgs.push(org1.id, org2.id);
    const s1 = await seedSchool(admin, 'In Org 1');
    const s2 = await seedSchool(admin, 'In Org 2');
    schools.push(s1.id, s2.id);
    await admin.query(`UPDATE schools SET organization_id = $1 WHERE id = $2`, [org1.id, s1.id]);
    await admin.query(`UPDATE schools SET organization_id = $1 WHERE id = $2`, [org2.id, s2.id]);
    await seedStudent(admin, s1.id, 'Secret Student Name');
    await seedStudent(admin, s1.id, 'Another Student');
    await seedStudent(admin, s2.id, 'Other Org Student');
    await admin.query(`INSERT INTO halaqat (school_id, name) VALUES ($1, 'Secret Halaqa')`, [s1.id]);

    const orgAdmin = await userWithToken();
    await admin.query(`INSERT INTO org_memberships (user_id, organization_id) VALUES ($1,$2)`, [orgAdmin.id, org1.id]);

    const r = await http().get(`/organizations/${org1.id}/summary`).set(bearer(orgAdmin.token)).expect(200);
    expect(r.body.schools).toHaveLength(1);
    expect(r.body.schools[0]).toEqual({ school_id: s1.id, name: 'In Org 1', status: 'active', students: 2, halaqat: 1, teachers: 0 });
    expect(JSON.stringify(r.body)).not.toMatch(/Secret|Another|Other Org/);

    await http().get(`/organizations/${org2.id}/summary`).set(bearer(orgAdmin.token)).expect(404);
    const schoolAdmin = await userWithToken({ school: s1.id, role: 'school_admin' });
    await http().get(`/organizations/${org1.id}/summary`).set(bearer(schoolAdmin.token)).expect(404);
    await http().get(`/organizations/${org1.id}/summary`).set(bearer(platform)).expect(200);
  });
});
