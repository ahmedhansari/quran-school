import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { uuidv7 } from '../helpers/uuid7.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';

/** Phase 2, module 8 (specs/003-phase-2): moving a student to another school, FR-014. */
const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A: string;
let B: string;
let C: string;
let edA: string;
let edB: string;
let adminA: { id: string; token: string };
let adminB: { id: string; token: string };
let adminC: { id: string; token: string };
let teacherA: { id: string; token: string };
let guardian: { id: string; token: string };
let other: { id: string; token: string };
let S1: string;
let S2: string;
let H1: string;
let eventsBefore: number;

const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school });
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  const token = (await http().post('/auth/login').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token as string;
  return { id: u.id, token };
}
const offer = (token = guardian.token, student = S1) => http().post(`/guardian/children/${student}/transfer-code`).set(as(token, A));
const redeem = (code: string, token = adminB.token, school = B) => http().post('/transfers/redeem').set(as(token, school)).send({ code });
const approve = (id: string, token = adminA.token, school = A) => http().post(`/transfers/${id}/approve`).set(as(token, school));
const complete = (id: string, token = adminB.token, school = B) => http().post(`/transfers/${id}/complete`).set(as(token, school));

describe('transfer between schools (FR-014)', () => {
  beforeAll(async () => {
    app = await createApp();
    const a = await seedSchool(admin, 'A');
    const b = await seedSchool(admin, 'B');
    const c = await seedSchool(admin, 'C');
    [A, B, C] = [a.id, b.id, c.id];
    [edA, edB] = [a.edition, b.edition];
    schools.push(A, B, C);
    for (const s of [A, B, C]) await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'transfers',true)`, [s]);
    // Two editions that lay surah 1 out differently: A has it all on page 1, B splits it over two pages.
    for (let ayah = 1; ayah <= 7; ayah++) {
      await admin.query(`INSERT INTO ayah_pages (edition_id, surah, ayah, page, juz) VALUES ($1,1,$2,1,1),($3,1,$2,$4,1)`, [edA, ayah, edB, ayah <= 4 ? 1 : 2]);
    }
    adminA = await member(A, 'school_admin');
    adminB = await member(B, 'school_admin');
    adminC = await member(C, 'school_admin');
    teacherA = await member(A, 'teacher');
    guardian = await member(A, 'guardian');
    other = await member(A, 'guardian');
    const post = async (path: string, body: object) => (await http().post(path).set(as(adminA.token, A)).send(body).expect(201)).body;
    H1 = (await post('/halaqat', { name: 'H1' })).id;
    await post(`/halaqat/${H1}/teachers`, { user_id: teacherA.id });
    S1 = (await post('/students', { full_name: 'Moving Student', gender: 'm', birth_date: '2015-05-05' })).id;
    await post(`/halaqat/${H1}/enrollments`, { student_id: S1 });
    S2 = (await post('/students', { full_name: 'Staying Student', gender: 'f' })).id;
    await admin.query(`INSERT INTO guardian_links (guardian_user_id, student_id, school_id) VALUES ($1,$2,$3),($1,$4,$3)`, [guardian.id, S1, A, S2]);
    const mem = (await admin.query(`SELECT id FROM memberships WHERE user_id = $1 AND school_id = $2`, [teacherA.id, A])).rows[0].id;
    const ev = (type: string, from: number, to: number, grade: number) =>
      admin.query(
        `INSERT INTO recitation_events (id, school_id, student_id, halaqa_id, teacher_membership_id, type, mushaf_edition_id, from_surah, from_ayah, to_surah, to_ayah, grade, note, recorded_at, device_id, app_version, schema_version)
         VALUES ($1,$2,$3,$4,$5,$6,$7,1,$8,1,$9,$10,'private teacher remark', now() - interval '1 day', 'd', '1.0.0', 1)`, [uuidv7(), A, S1, H1, mem, type, edA, from, to, grade]);
    await ev('new', 1, 7, 5);
    await ev('minor_review', 1, 4, 5);
    eventsBefore = (await admin.query(`SELECT count(*)::int AS n FROM recitation_events WHERE school_id = $1`, [A])).rows[0].n;
  });
  afterAll(async () => {
    await admin.query(`DELETE FROM transfer_requests WHERE from_school_id = ANY($1) OR to_school_id = ANY($1)`, [schools]);
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
  });

  it('is off until the school switches the feature on', async () => {
    await admin.query(`UPDATE feature_flags SET enabled = false WHERE school_id = $1 AND feature = 'transfers'`, [A]);
    await offer().expect(403);
    await admin.query(`UPDATE feature_flags SET enabled = true WHERE school_id = $1 AND feature = 'transfers'`, [A]);
  });

  it('starts only with the guardian\'s own consent, given as a one-time code (scenario 1)', async () => {
    await offer(other.token).expect(404); // not their child
    await offer(teacherA.token).expect(403);
    const r = await offer().expect(201);
    expect(r.body.code).toMatch(/^[A-Z0-9]{10}$/);
    expect(r.body.expires_at).toBeTruthy();
    // Nothing exists in the receiving school yet, and it cannot guess a code.
    await redeem('AAAAAAAAAA').expect(404);
    expect((await http().get('/transfers').set(as(adminB.token, B)).expect(200)).body.items).toEqual([]);
    const row = (await admin.query(`SELECT code_hash, guardian_consent_at FROM transfer_requests WHERE from_school_id = $1`, [A])).rows[0];
    expect(row.guardian_consent_at).not.toBeNull();
    expect(row.code_hash).not.toBe(r.body.code); // only a hash is kept
  });

  it('moves nothing, and shows the receiving school nothing, until both sides approve (scenario 1)', async () => {
    const code = (await offer().expect(201)).body.code as string;
    const claimed = (await redeem(code).expect(201)).body;
    expect(claimed).toMatchObject({ status: 'claimed' });
    expect(JSON.stringify(claimed)).not.toMatch(/Moving Student/);
    await redeem(code, adminC.token, C).expect(404); // a code works once
    await complete(claimed.id).expect(409); // the school of origin has not approved
    expect((await admin.query(`SELECT count(*)::int AS n FROM students WHERE school_id = $1`, [B])).rows[0].n).toBe(0);
    const view = (await http().get('/transfers').set(as(adminB.token, B)).expect(200)).body.items[0];
    expect(view).toMatchObject({ id: claimed.id, status: 'claimed', direction: 'incoming' });
    expect(view.summary).toBeUndefined();
    // The origin school's admin sees it as outgoing; others cannot touch it.
    expect((await http().get('/transfers').set(as(adminA.token, A)).expect(200)).body.items[0]).toMatchObject({ id: claimed.id, direction: 'outgoing', student_name: 'Moving Student' });
    await approve(claimed.id, adminB.token, B).expect(403); // the receiving school cannot approve for the origin
    await approve(claimed.id, adminC.token, C).expect(404);
    await approve(claimed.id, teacherA.token).expect(403);
    await complete(claimed.id, adminC.token, C).expect(404);
  });

  it('copies a summary, with pages counted by the receiving school\'s edition (scenarios 2 and 3)', async () => {
    const id = (await admin.query(`SELECT id FROM transfer_requests WHERE status = 'claimed' AND from_school_id = $1`, [A])).rows[0].id as string;
    await approve(id).expect(201).expect((r) => expect(r.body.status).toBe('ready'));
    const done = (await complete(id).expect(201)).body;
    expect(done).toMatchObject({ status: 'completed', student_id: expect.any(String) });
    const st = (await admin.query(`SELECT full_name, gender, birth_date::text AS birth_date, global_student_id, status FROM students WHERE id = $1 AND school_id = $2`, [done.student_id, B])).rows[0];
    const old = (await admin.query(`SELECT global_student_id FROM students WHERE id = $1`, [S1])).rows[0];
    expect(st).toMatchObject({ full_name: 'Moving Student', gender: 'm', birth_date: '2015-05-05', status: 'active' });
    expect(st.global_student_id).toBe(old.global_student_id);

    const summary = (await http().get(`/transfers/${id}/summary`).set(as(adminB.token, B)).expect(200)).body;
    expect(summary.memorised).toEqual([[1, 1, 1, 7]]);
    expect(summary.solid).toEqual([[1, 1, 1, 4]]);
    expect(summary.source_pages).toMatchObject({ memorised: 1, solid: 0.57 }); // A: all of surah 1 is one page; 4 of 7 ayahs
    expect(summary.pages).toMatchObject({ memorised: 2, solid: 1 }); // B: page 1 holds ayahs 1-4, page 2 holds 5-7
    expect(summary.last_new).toEqual([1, 7]);
    // What stays private to the origin school is not in it (FR-014b).
    expect(JSON.stringify(summary)).not.toMatch(/private teacher remark|grade|note|message|teacher/);
  });

  it('keeps the origin school\'s events with it, and ends the student there', async () => {
    expect((await admin.query(`SELECT count(*)::int AS n FROM recitation_events WHERE school_id = $1`, [A])).rows[0].n).toBe(eventsBefore);
    expect((await admin.query(`SELECT count(*)::int AS n FROM recitation_events WHERE school_id = $1`, [B])).rows[0].n).toBe(0);
    expect((await admin.query(`SELECT status FROM students WHERE id = $1`, [S1])).rows[0].status).toBe('transferred');
    expect((await admin.query(`SELECT count(*)::int AS n FROM enrollments WHERE student_id = $1 AND to_date IS NULL`, [S1])).rows[0].n).toBe(0);
    // The receiving school's admin cannot read the origin school's student directly.
    await http().get(`/students/${S1}`).set(as(adminB.token, B)).expect(404);
  });

  it('cannot be completed twice, nor after it expired or was cancelled', async () => {
    const id = (await admin.query(`SELECT id FROM transfer_requests WHERE status = 'completed' AND from_school_id = $1`, [A])).rows[0].id as string;
    await complete(id).expect(409);
    await approve(id).expect(409);
    const code = (await offer(guardian.token, S2).expect(201)).body.code as string;
    await admin.query(`UPDATE transfer_requests SET expires_at = now() - interval '1 minute' WHERE status = 'offered' AND from_school_id = $1`, [A]);
    await redeem(code).expect(404);
  });

  it('lets the guardian withdraw an offer before it is used', async () => {
    await offer().expect(409).expect((r) => expect(r.body.code ?? r.body.error?.code).toBe('STUDENT_NOT_ACTIVE')); // already moved
    const r = await offer(guardian.token, S2).expect(201);
    const row = (await admin.query(`SELECT id FROM transfer_requests WHERE status = 'offered' AND from_school_id = $1`, [A])).rows[0];
    await http().delete(`/guardian/transfer-offers/${row.id}`).set(as(other.token, A)).expect(404);
    await http().delete(`/guardian/transfer-offers/${row.id}`).set(as(guardian.token, A)).expect(200);
    await redeem(r.body.code).expect(404);
  });
});
