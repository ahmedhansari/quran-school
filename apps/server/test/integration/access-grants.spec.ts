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
let adminB: string;
let teacherA: string;
let girlsSection: string;
let boysSection: string;
let girlsHalaqa: string;
let boysHalaqa: string;
let girlsKid: string;
let boysKid: string;

const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school });
const tokenFor = async (phone: string) => (await http().post('/auth/login').send({ phone, password: PASSWORD }).expect(201)).body.access_token as string;
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  return { id: u.id, token: await tokenFor(u.phone) };
}
const grant = (userId: string, body: Record<string, unknown>, token = adminA, school = A.id) =>
  http().post('/access-grants').set(as(token, school)).send({ user_id: userId, ...body });
const ids = (r: { body: { items?: { id: string }[] } | { id: string }[] }) =>
  (Array.isArray(r.body) ? r.body : (r.body.items ?? [])).map((x) => x.id);

describe('access grants and the read-only supervisor (T074)', () => {
  beforeAll(async () => {
    app = await createApp();
    A = await seedSchool(admin, 'A');
    B = await seedSchool(admin, 'B');
    schools.push(A.id, B.id);
    adminA = (await member(A.id, 'school_admin')).token;
    adminB = (await member(B.id, 'school_admin')).token;
    teacherA = (await member(A.id, 'teacher')).token;
    const post = async (path: string, body: object) => (await http().post(path).set(as(adminA, A.id)).send(body).expect(201)).body.id as string;
    girlsSection = await post('/sections', { name: 'Girls', gender: 'f' });
    boysSection = await post('/sections', { name: 'Boys', gender: 'm' });
    girlsHalaqa = await post('/halaqat', { name: 'Girls Halaqa', section_id: girlsSection });
    boysHalaqa = await post('/halaqat', { name: 'Boys Halaqa', section_id: boysSection });
    girlsKid = await post('/students', { full_name: 'Girl Student', gender: 'f' });
    boysKid = await post('/students', { full_name: 'Boy Student', gender: 'm' });
    await post(`/halaqat/${girlsHalaqa}/enrollments`, { student_id: girlsKid });
    await post(`/halaqat/${boysHalaqa}/enrollments`, { student_id: boysKid });
  });
  afterAll(async () => {
    await app.close();
    await cleanup(admin, { users, schools });
    await admin.end();
  });

  it('only the school admin grants, lists and revokes', async () => {
    const sup = await member(A.id, 'supervisor');
    await http().post('/access-grants').set(as(teacherA, A.id)).send({ user_id: sup.id, scope_type: 'school' }).expect(403);
    await http().get('/access-grants').set(as(teacherA, A.id)).expect(403);
    await http().post('/access-grants').send({ user_id: sup.id, scope_type: 'school' }).expect(401);
    await http().post('/access-grants').set(as(sup.token, A.id)).send({ user_id: sup.id, scope_type: 'school' }).expect(403);
  });

  it('validates the target and the scope', async () => {
    const sup = await member(A.id, 'supervisor');
    const teacher = await member(A.id, 'teacher');
    await grant(teacher.id, { scope_type: 'school' }).expect(404); // not a supervisor
    await grant(randomUUID(), { scope_type: 'school' }).expect(404);
    await grant(sup.id, { scope_type: 'school', scope_id: girlsSection }).expect(422);
    await grant(sup.id, { scope_type: 'section' }).expect(422);
    await grant(sup.id, { scope_type: 'galaxy' }).expect(422);
    await grant(sup.id, { scope_type: 'section', scope_id: randomUUID() }).expect(404);
    // a section of another school cannot be used
    const foreign = (await http().post('/sections').set(as(adminB, B.id)).send({ name: 'Other', gender: 'f' }).expect(201)).body.id;
    await grant(sup.id, { scope_type: 'section', scope_id: foreign }).expect(404);
    const ok = await grant(sup.id, { scope_type: 'section', scope_id: girlsSection }).expect(201);
    expect(ok.body).toMatchObject({ scope_type: 'section', scope_id: girlsSection, revoked_at: null });
    await grant(sup.id, { scope_type: 'section', scope_id: girlsSection }).expect(409);
  });

  it('a section-scoped supervisor sees only that section, read-only', async () => {
    const sup = await member(A.id, 'supervisor');
    expect(ids(await http().get('/halaqat').set(as(sup.token, A.id)).expect(200))).toEqual([]);
    expect(ids(await http().get('/students').set(as(sup.token, A.id)).expect(200))).toEqual([]);

    await grant(sup.id, { scope_type: 'section', scope_id: girlsSection }).expect(201);
    expect(ids(await http().get('/halaqat').set(as(sup.token, A.id)).expect(200))).toEqual([girlsHalaqa]);
    expect(ids(await http().get('/students').set(as(sup.token, A.id)).expect(200))).toEqual([girlsKid]);
    expect(ids(await http().get(`/students?halaqa_id=${boysHalaqa}`).set(as(sup.token, A.id)).expect(200))).toEqual([]);

    await http().post('/students').set(as(sup.token, A.id)).send({ full_name: 'Nope Nope', gender: 'f' }).expect(403);
    await http().patch(`/halaqat/${girlsHalaqa}`).set(as(sup.token, A.id)).send({ name: 'Renamed' }).expect(403);
    await http().post(`/halaqat/${girlsHalaqa}/enrollments`).set(as(sup.token, A.id)).send({ student_id: boysKid }).expect(403);
    await http().post('/sections').set(as(sup.token, A.id)).send({ name: 'Nope', gender: 'f' }).expect(403);
    await http().get('/halaqat').set(as(sup.token, B.id)).expect(404); // another school stays hidden
  });

  it('halaqa-scoped and school-scoped grants widen or narrow correctly', async () => {
    const one = await member(A.id, 'supervisor');
    await grant(one.id, { scope_type: 'halaqa', scope_id: boysHalaqa }).expect(201);
    expect(ids(await http().get('/halaqat').set(as(one.token, A.id)).expect(200))).toEqual([boysHalaqa]);
    expect(ids(await http().get('/students').set(as(one.token, A.id)).expect(200))).toEqual([boysKid]);

    const all = await member(A.id, 'supervisor');
    await grant(all.id, { scope_type: 'school' }).expect(201);
    expect((ids(await http().get('/halaqat').set(as(all.token, A.id)).expect(200))).sort()).toEqual([girlsHalaqa, boysHalaqa].sort());
    expect((ids(await http().get('/students').set(as(all.token, A.id)).expect(200))).sort()).toEqual([girlsKid, boysKid].sort());
  });

  it('revoking stops access at once and both steps are audited', async () => {
    const sup = await member(A.id, 'supervisor');
    const g = (await grant(sup.id, { scope_type: 'school' }).expect(201)).body;
    expect(ids(await http().get('/halaqat').set(as(sup.token, A.id)).expect(200)).length).toBeGreaterThan(0);

    await http().delete(`/access-grants/${g.id}`).set(as(adminB, B.id)).expect(404);
    await http().delete(`/access-grants/${g.id}`).set(as(teacherA, A.id)).expect(403);
    const r = await http().delete(`/access-grants/${g.id}`).set(as(adminA, A.id)).expect(200);
    expect(r.body.revoked_at).not.toBeNull();
    expect(ids(await http().get('/halaqat').set(as(sup.token, A.id)).expect(200))).toEqual([]);
    await http().delete(`/access-grants/${g.id}`).set(as(adminA, A.id)).expect(409);

    const active = await http().get('/access-grants').set(as(adminA, A.id)).expect(200);
    expect(ids(active)).not.toContain(g.id);
    const log = await admin.query(`SELECT action FROM audit_log WHERE entity_id = $1 ORDER BY at`, [g.id]);
    expect(log.rows.map((x) => x.action)).toEqual(['access_grant.revoke']);
    const created = await admin.query(`SELECT count(*)::int AS n FROM audit_log WHERE school_id = $1 AND action = 'access_grant.create'`, [A.id]);
    expect(created.rows[0].n).toBeGreaterThan(0);
  });

  it('a teacher who is also a supervisor gets the union of both', async () => {
    const both = await member(A.id, 'teacher');
    await seedMembership(admin, both.id, A.id, 'supervisor');
    await http().post(`/halaqat/${boysHalaqa}/teachers`).set(as(adminA, A.id)).send({ user_id: both.id }).expect(201);
    await grant(both.id, { scope_type: 'section', scope_id: girlsSection }).expect(201);
    expect(ids(await http().get('/halaqat').set(as(both.token, A.id)).expect(200)).sort()).toEqual([girlsHalaqa, boysHalaqa].sort());
  });
});
