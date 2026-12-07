import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import { strFromU8, unzipSync } from 'fflate';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedStudent, seedUser } from '../helpers/app.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A: { id: string };
let B: { id: string };
let adminA: string;
let adminB: string;
let teacherA: string;
let adminAUser: string;

const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school });
const tokenFor = async (phone: string) => (await http().post('/auth/login').send({ phone, password: PASSWORD }).expect(201)).body.access_token as string;

async function waitDone(id: string, token = adminA, school = A.id) {
  for (let i = 0; i < 100; i++) {
    const r = await http().get(`/exports/${id}`).set(as(token, school)).expect(200);
    if (r.body.status === 'done' || r.body.status === 'failed') return r.body;
    await new Promise((res) => setTimeout(res, 100));
  }
  throw new Error('export did not finish');
}
const download = async (url: string) => {
  const r = await http().get(url.replace('/api/v1', '')).buffer(true).parse((res, cb) => {
    const chunks: Buffer[] = [];
    res.on('data', (c: Buffer) => chunks.push(c));
    res.on('end', () => cb(null, Buffer.concat(chunks)));
  });
  return r;
};

describe('school data export (T090, T091)', () => {
  beforeAll(async () => {
    app = await createApp();
    A = await seedSchool(admin, 'A');
    B = await seedSchool(admin, 'B');
    schools.push(A.id, B.id);
    const a = await seedUser(admin, { name: 'Admin Of A' });
    const b = await seedUser(admin);
    const t = await seedUser(admin);
    users.push(a.id, b.id, t.id);
    adminAUser = a.id;
    await seedMembership(admin, a.id, A.id, 'school_admin');
    await seedMembership(admin, b.id, B.id, 'school_admin');
    await seedMembership(admin, t.id, A.id, 'teacher');
    adminA = await tokenFor(a.phone);
    adminB = await tokenFor(b.phone);
    teacherA = await tokenFor(t.phone);
  });
  afterAll(async () => {
    await app.close();
    await cleanup(admin, { users, schools });
    await admin.end();
  });

  it('only the school admin requests and reads exports; other schools see nothing (404)', async () => {
    await http().post('/exports').set(as(teacherA, A.id)).expect(403);
    await http().post('/exports').expect(401);
    const r = await http().post('/exports').set(as(adminA, A.id)).expect(201);
    expect(['queued', 'running', 'done']).toContain(r.body.status);
    await http().get(`/exports/${r.body.id}`).set(as(adminB, B.id)).expect(404);
    await http().get(`/exports/${r.body.id}`).set(as(teacherA, A.id)).expect(403);
    await waitDone(r.body.id);
  });

  it('builds a ZIP of CSV and JSON per table with only this school’s rows and no secrets', async () => {
    await seedStudent(admin, A.id, 'طالب، "مثال"\nسطر');
    await seedStudent(admin, B.id, 'Other School Kid');
    await admin.query(`UPDATE exports SET status = 'done' WHERE school_id = $1`, [A.id]); // free the "one at a time" slot

    const r = await http().post('/exports').set(as(adminA, A.id)).expect(201);
    const done = await waitDone(r.body.id);
    expect(done.status).toBe('done');
    expect(done.download_url).toMatch(/\/exports\/.+\/download\?s=.+&exp=\d+&sig=/);
    expect(new Date(done.expires_at).getTime() - Date.now()).toBeGreaterThan(23.9 * 3_600_000);

    const dl = await download(done.download_url);
    expect(dl.status).toBe(200);
    expect(dl.headers['content-type']).toContain('zip');
    const files = unzipSync(new Uint8Array(dl.body as Buffer));
    const names = Object.keys(files);
    for (const t of ['students', 'memberships', 'users', 'halaqat', 'sections', 'enrollments', 'guardian_links', 'access_grants', 'feature_flags']) {
      expect(names).toContain(`${t}.csv`);
      expect(names).toContain(`${t}.json`);
    }
    expect(names).toContain('manifest.json');

    const students = JSON.parse(strFromU8(files['students.json']!)) as { full_name: string; school_id: string }[];
    expect(students.map((s) => s.full_name)).toContain('طالب، "مثال"\nسطر');
    expect(students.every((s) => s.school_id === A.id)).toBe(true);
    const everything = names.map((n) => strFromU8(files[n]!)).join('\n');
    expect(everything).not.toContain('Other School Kid');
    expect(everything).not.toMatch(/password_hash|code_hash|\$argon2/);

    const csv = strFromU8(files['students.csv']!);
    expect(Array.from(files['students.csv']!.slice(0, 3))).toEqual([0xef, 0xbb, 0xbf]); // BOM so Excel reads Arabic correctly
    expect(csv).toContain('"طالب، ""مثال""\nسطر"'); // commas, quotes and newlines are escaped

    const usersJson = JSON.parse(strFromU8(files['users.json']!)) as { id: string; phone: string }[];
    expect(usersJson.map((u) => u.id)).toContain(adminAUser);
    expect(usersJson.every((u) => !('password_hash' in u))).toBe(true);
    const manifest = JSON.parse(strFromU8(files['manifest.json']!));
    expect(manifest.school_id).toBe(A.id);
    expect(manifest.tables.students).toBe(students.length);
  });

  it('the link works only with its own signature and only for 24 hours', async () => {
    await admin.query(`UPDATE exports SET status = 'done' WHERE school_id = $1`, [A.id]);
    const r = await http().post('/exports').set(as(adminA, A.id)).expect(201);
    const done = await waitDone(r.body.id);
    await http().get(done.download_url.replace('/api/v1', '').replace(/sig=.{4}/, 'sig=0000')).expect(404);
    await http().get(`/exports/${r.body.id}/download`).expect(404);

    await admin.query(`UPDATE exports SET expires_at = now() - interval '1 minute' WHERE id = $1`, [r.body.id]);
    const gone = await http().get(`/exports/${r.body.id}`).set(as(adminA, A.id)).expect(410);
    expect(gone.body.error.code).toBe('EXPORT_EXPIRED');
    await http().get(done.download_url.replace('/api/v1', '')).expect(410);
  });

  it('refuses a second request while one is still being prepared', async () => {
    await admin.query(`UPDATE exports SET status = 'done' WHERE school_id = $1`, [A.id]);
    await admin.query(`INSERT INTO exports (school_id, requested_by, status) VALUES ($1,$2,'running')`, [A.id, adminAUser]);
    const r = await http().post('/exports').set(as(adminA, A.id)).expect(409);
    expect(r.body.error.code).toBe('EXPORT_IN_PROGRESS');
    // the other school is not blocked by it
    await http().post('/exports').set(as(adminB, B.id)).expect(201);
  });

  it('records the request in the audit log', async () => {
    const { rows } = await admin.query(`SELECT count(*)::int AS n FROM audit_log WHERE school_id = $1 AND action = 'export.request'`, [A.id]);
    expect(rows[0].n).toBeGreaterThanOrEqual(1);
  });
});
