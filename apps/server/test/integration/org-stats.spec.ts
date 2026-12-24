import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedSchool, seedStudent, seedUser } from '../helpers/app.js';
import { OrgStatsService } from '../../src/modules/org-stats/org-stats.service.js';

/** Phase 2, module 9 (specs/003-phase-2): statistics for the supervising organisation, FR-073. */
const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
const orgs: string[] = [];
let org: string;
let big: string; // 6 students, feature on
let small: string; // 3 students, feature on
let off: string; // feature off
let outside: string; // not in the organisation
let orgUser: { id: string; token: string };
let stranger: { id: string; token: string };
let platform: { id: string; token: string };

const day = (ago: number) => new Date(Date.now() - ago * 86_400_000).toISOString().slice(0, 10);
const http = () => request(app.getHttpServer());
const bearer = (t: string) => ({ Authorization: `Bearer ${t}` });
async function login(phone: string) {
  return (await http().post('/auth/login').send({ phone, password: PASSWORD }).expect(201)).body.access_token as string;
}
async function person(opts: { platformAdmin?: boolean } = {}) {
  const u = await seedUser(admin, opts);
  users.push(u.id);
  return { id: u.id, token: await login(u.phone) };
}
async function school(name: string, students: number, flag: boolean, inOrg = true) {
  const s = (await seedSchool(admin, name)).id;
  schools.push(s);
  if (inOrg) await admin.query(`UPDATE schools SET organization_id = $2 WHERE id = $1`, [s, org]);
  if (flag) await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'org_stats',true)`, [s]);
  for (let i = 0; i < students; i++) await seedStudent(admin, s, `Secret Name ${name} ${i}`);
  return s;
}
const stat = (schoolId: string, ago: number, attendance: number, newPages: number, solid: number, review: number) =>
  admin.query(
    `INSERT INTO daily_school_stats (school_id, halaqa_id, stat_date, attendance_rate, new_pages, solid_pages, review_success_rate) VALUES ($1,NULL,$2,$3,$4,$5,$6)`,
    [schoolId, day(ago), attendance, newPages, solid, review]);
const stats = (token: string, id = org, q = `?from=${day(7)}&to=${day(0)}`) => http().get(`/organizations/${id}/stats${q}`).set(bearer(token));

describe('organisation statistics (FR-073)', () => {
  beforeAll(async () => {
    app = await createApp();
    org = (await admin.query(`INSERT INTO organizations (name) VALUES ('Stats Org') RETURNING id`)).rows[0].id;
    orgs.push(org);
    big = await school('Big', 6, true);
    small = await school('Small', 3, true);
    off = await school('Off', 6, false);
    outside = await school('Outside', 6, true, false);
    orgUser = await person();
    stranger = await person();
    platform = await person({ platformAdmin: true });
    await admin.query(`INSERT INTO org_memberships (user_id, organization_id) VALUES ($1,$2)`, [orgUser.id, org]);
    for (const [s, a, n, so, r] of [[big, 0.9, 2, 5, 0.8], [small, 0.5, 1, 2, 0.5], [off, 0.7, 4, 9, 0.7], [outside, 0.6, 3, 3, 0.6]] as const) {
      await stat(s, 2, a, n, so, r);
      await stat(s, 1, a, n, so, r);
    }
    const svc = app.get(OrgStatsService);
    for (const ago of [2, 1]) await svc.collect(day(ago));
  });
  afterAll(async () => {
    await admin.query(`DELETE FROM org_daily_stats WHERE school_id = ANY($1)`, [schools]);
    await admin.query(`DELETE FROM daily_school_stats WHERE school_id = ANY($1)`, [schools]);
    await cleanup(admin, { users, schools, orgs });
    await app.close();
    await admin.end();
  });

  it('shows the organisation its schools\' numbers side by side, and no names (scenario 1)', async () => {
    const r = (await stats(orgUser.token).expect(200)).body;
    const row = r.schools.find((s: { school_id: string }) => s.school_id === big);
    expect(row).toMatchObject({ name: 'Big', students: 6, suppressed: false });
    expect(row.attendance_rate).toBeCloseTo(0.9, 3);
    expect(row.new_pages).toBeCloseTo(4, 2); // summed over the two days
    expect(row.solid_pages).toBeCloseTo(5, 2); // the latest figure
    expect(row.review_success_rate).toBeCloseTo(0.8, 3);
    expect(JSON.stringify(r)).not.toMatch(/Secret Name/);
  });

  it('hides a group of fewer than 5 students so no one can be picked out (FR-073b)', async () => {
    const r = (await stats(orgUser.token).expect(200)).body;
    const row = r.schools.find((s: { school_id: string }) => s.school_id === small);
    expect(row).toMatchObject({ name: 'Small', suppressed: true, attendance_rate: null, new_pages: null, solid_pages: null, review_success_rate: null });
    expect(row.students).toBeNull();
    // The total cannot be used to work the hidden school's figures out.
    expect(r.total).toMatchObject({ students: 6, schools: 1 });
    expect(r.total.new_pages).toBeCloseTo(4, 2);
  });

  it('leaves out a school that turned the module off or is not in the organisation (scenario 2)', async () => {
    const ids = (await stats(orgUser.token).expect(200)).body.schools.map((s: { school_id: string }) => s.school_id);
    expect(ids).toEqual(expect.arrayContaining([big, small]));
    expect(ids).not.toContain(off);
    expect(ids).not.toContain(outside);
    // Leaving the organisation removes it at once, with its history kept in the table.
    await admin.query(`UPDATE schools SET organization_id = NULL WHERE id = $1`, [big]);
    expect((await stats(orgUser.token).expect(200)).body.schools.map((s: { school_id: string }) => s.school_id)).not.toContain(big);
    await admin.query(`UPDATE schools SET organization_id = $2 WHERE id = $1`, [big, org]);
    await admin.query(`UPDATE feature_flags SET enabled = false WHERE school_id = $1 AND feature = 'org_stats'`, [big]);
    expect((await stats(orgUser.token).expect(200)).body.schools.map((s: { school_id: string }) => s.school_id)).not.toContain(big);
    await admin.query(`UPDATE feature_flags SET enabled = true WHERE school_id = $1 AND feature = 'org_stats'`, [big]);
    expect((await admin.query(`SELECT count(*)::int AS n FROM org_daily_stats WHERE school_id = $1`, [big])).rows[0].n).toBe(2);
  });

  it('collects each night from the nightly table, once per day', async () => {
    const svc = app.get(OrgStatsService);
    await stat(big, 3, 0.1, 9, 9, 0.1);
    await svc.collect(day(3));
    await svc.collect(day(3));
    expect((await admin.query(`SELECT count(*)::int AS n FROM org_daily_stats WHERE school_id = $1 AND stat_date = $2`, [big, day(3)])).rows[0].n).toBe(1);
    // A school outside any organisation is never collected.
    expect((await admin.query(`SELECT count(*)::int AS n FROM org_daily_stats WHERE school_id = $1`, [outside])).rows[0].n).toBe(0);
  });

  it('is for the organisation\'s own members and the platform admin only', async () => {
    await stats(stranger.token).expect(404);
    await stats(platform.token).expect(200);
    await http().get(`/organizations/${org}/stats`).expect(401);
    await stats(orgUser.token, randomUUID()).expect(404);
    await stats(orgUser.token, org, '').expect(422);
    await stats(orgUser.token, org, `?from=${day(0)}&to=${day(7)}`).expect(422);
    await stats(orgUser.token, org, '?from=2026-02-30&to=2026-03-01').expect(422);
  });
});
