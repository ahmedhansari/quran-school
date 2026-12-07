import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A = '', B = '';
let adminA = '', teacherA = '', adminB = '';

// 1x1 PNG and a minimal JPEG header
const PNG = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==', 'base64');
const JPG = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.alloc(40, 1)]);

const http = () => request(app.getHttpServer());
const as = (t: string, s: string) => ({ Authorization: `Bearer ${t}`, 'X-School-Id': s });
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  return (await http().post('/auth/login').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token as string;
}
const put = (buf: Buffer, name = 'logo.png', type = 'image/png', token = adminA, school = A) =>
  http().put('/school-logo').set(as(token, school)).attach('file', buf, { filename: name, contentType: type });

describe('optional school logo (T110)', () => {
  beforeAll(async () => {
    app = await createApp();
    A = (await seedSchool(admin, 'A')).id;
    B = (await seedSchool(admin, 'B')).id;
    schools.push(A, B);
    adminA = await member(A, 'school_admin');
    teacherA = await member(A, 'teacher');
    adminB = await member(B, 'school_admin');
  });
  afterAll(async () => {
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
  });

  it('is optional: a school without a logo gets 404 and has_logo=false', async () => {
    await http().get('/school-logo').set(as(adminA, A)).expect(404);
    const s = await http().get(`/schools/${A}`).set({ Authorization: `Bearer ${adminA}` }).expect(200);
    expect(s.body.has_logo).toBe(false);
  });

  it('the school admin uploads a PNG; any member can read it back; has_logo becomes true', async () => {
    await put(PNG).expect(200);
    const res = await http().get('/school-logo').set(as(teacherA, A)).expect(200);
    expect(res.headers['content-type']).toMatch(/image\/png/);
    expect(Buffer.compare(res.body, PNG)).toBe(0);
    const s = await http().get(`/schools/${A}`).set({ Authorization: `Bearer ${adminA}` });
    expect(s.body.has_logo).toBe(true);
  });

  it('a teacher cannot change the logo', async () => {
    await put(PNG, 'logo.png', 'image/png', teacherA).expect(403);
  });

  it('only PNG or JPEG by content, not by name or declared type; SVG and GIF are refused', async () => {
    await put(Buffer.from('<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>'), 'logo.svg', 'image/svg+xml').expect(422);
    await put(Buffer.from('GIF89a......'), 'logo.gif', 'image/gif').expect(422);
    await put(Buffer.from('just text'), 'logo.png', 'image/png').expect(422);
    await http().put('/school-logo').set(as(adminA, A)).expect(422); // no file
  });

  it('refuses a logo larger than 512 KB', async () => {
    await put(Buffer.concat([PNG, Buffer.alloc(600 * 1024)])).expect(413);
  });

  it('replacing with a JPEG serves the JPEG', async () => {
    await put(JPG, 'logo.jpg', 'image/jpeg').expect(200);
    const res = await http().get('/school-logo').set(as(adminA, A)).expect(200);
    expect(res.headers['content-type']).toMatch(/image\/jpeg/);
    expect(Buffer.compare(res.body, JPG)).toBe(0);
  });

  it("another school never sees this school's logo", async () => {
    await http().get('/school-logo').set(as(adminB, B)).expect(404);
    await http().get('/school-logo').set(as(adminB, A)).expect(404); // not a member of A
  });

  it('removing it returns the school to no logo, and both changes are audited', async () => {
    await http().delete('/school-logo').set(as(adminA, A)).expect(200);
    await http().get('/school-logo').set(as(adminA, A)).expect(404);
    const { rows } = await admin.query(`SELECT DISTINCT action FROM audit_log WHERE school_id = $1 AND action LIKE 'school.logo%' ORDER BY action`, [A]);
    expect(rows.map((r) => r.action)).toEqual(['school.logo_remove', 'school.logo_set']);
  });
});
