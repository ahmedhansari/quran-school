import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { uuidv7 } from '../helpers/uuid7.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedStudent, seedUser } from '../helpers/app.js';

/** Phase 2, module 1 (specs/003-phase-2): the independent exam. */
const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A: string;
let B: string;
let adminA: string;
let adminB: string;
let teacher: { id: string; token: string };
let examiner: { id: string; token: string };
let guardian: { id: string; token: string };
let outsider: { id: string; token: string };
let S1: string; // taught by `teacher`
let studentB: string;
let H1: string;

const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school });
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  const token = (await http().post('/auth/login').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token as string;
  return { id: u.id, token };
}
const range = { from_surah: 78, from_ayah: 1, to_surah: 114, to_ayah: 6 };
const result = (over: Record<string, unknown> = {}) => ({
  id: uuidv7(), student_id: S1, ...range, score: 85, recorded_at: new Date().toISOString(), device_id: 'dev-1', app_version: '1.0.0', ...over,
});
const assign = (student = S1, examinerId = examiner.id, token = adminA, school = A) =>
  http().post('/exams/assignments').set(as(token, school)).send({ student_id: student, examiner_user_id: examinerId });
const setProgress = (student: string, solid: number) =>
  admin.query(
    `INSERT INTO student_progress (student_id, school_id, solid_pages) VALUES ($1,$2,$3)
     ON CONFLICT (student_id) DO UPDATE SET solid_pages = EXCLUDED.solid_pages`, [student, A, solid]);

describe('independent exam (FR-060, FR-061)', () => {
  beforeAll(async () => {
    app = await createApp();
    A = (await seedSchool(admin, 'A')).id;
    B = (await seedSchool(admin, 'B')).id;
    schools.push(A, B);
    for (const s of [A, B]) await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'exams',true)`, [s]);
    adminA = (await member(A, 'school_admin')).token;
    adminB = (await member(B, 'school_admin')).token;
    teacher = await member(A, 'teacher');
    examiner = await member(A, 'teacher');
    outsider = await member(A, 'teacher');
    guardian = await member(A, 'guardian');
    const post = async (path: string, body: object) => (await http().post(path).set(as(adminA, A)).send(body).expect(201)).body;
    H1 = (await post('/halaqat', { name: 'H1' })).id;
    const H2 = (await post('/halaqat', { name: 'H2' })).id;
    await post(`/halaqat/${H1}/teachers`, { user_id: teacher.id });
    await post(`/halaqat/${H2}/teachers`, { user_id: examiner.id });
    S1 = (await post('/students', { full_name: 'Exam Kid', gender: 'm' })).id;
    await post(`/halaqat/${H1}/enrollments`, { student_id: S1 });
    await admin.query(`INSERT INTO guardian_links (guardian_user_id, student_id, school_id) VALUES ($1,$2,$3)`, [guardian.id, S1, A]);
    studentB = await seedStudent(admin, B, 'Other School Kid');
    const ed = (await admin.query(`SELECT mushaf_edition_id AS e FROM schools WHERE id = $1`, [A])).rows[0].e;
    for (const [s, n] of [[78, 40], [114, 6]]) await admin.query(`INSERT INTO edition_surahs (edition_id, surah, ayah_count) VALUES ($1,$2,$3)`, [ed, s, n]);
  });
  afterAll(async () => {
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
  });

  it('is off until the school switches the feature on', async () => {
    await admin.query(`UPDATE feature_flags SET enabled = false WHERE school_id = $1 AND feature = 'exams'`, [A]);
    await http().get('/exams/ready').set(as(adminA, A)).expect(403).expect((r) => expect(r.body.code ?? r.body.error?.code).toBe('FEATURE_DISABLED'));
    await admin.query(`UPDATE feature_flags SET enabled = true WHERE school_id = $1 AND feature = 'exams'`, [A]);
    await http().get('/exams/ready').set(as(adminA, A)).expect(200);
  });

  it('lets only the school admin read and change the school settings (FR-060a)', async () => {
    const def = await http().get('/exams/settings').set(as(adminA, A)).expect(200);
    expect(def.body).toEqual({ unit_juz: 1, pass_mark: 70 });
    await http().put('/exams/settings').set(as(teacher.token, A)).send({ unit_juz: 5, pass_mark: 80 }).expect(403);
    await http().put('/exams/settings').set(as(adminA, A)).send({ unit_juz: 3, pass_mark: 80 }).expect(422);
    await http().put('/exams/settings').set(as(adminA, A)).send({ unit_juz: 1, pass_mark: 0 }).expect(422);
    await http().put('/exams/settings').set(as(adminA, A)).send({ unit_juz: 1, pass_mark: 70 }).expect(200);
  });

  it('rejects an examiner who teaches the student (FR-060b)', async () => {
    await assign(S1, teacher.id).expect(422).expect((r) => expect(JSON.stringify(r.body)).toContain('EXAMINER_TEACHES_STUDENT'));
    await assign(S1, guardian.id).expect(404); // not a teacher or supervisor of this school
    await assign(S1, outsider.id, adminB, B).expect(404);
    await assign(S1, examiner.id, teacher.token).expect(403);
    await assign(S1, examiner.id).expect(201);
  });

  it('lists a student as ready after a full unit of solid memorisation (scenario 1)', async () => {
    await setProgress(S1, 19);
    expect((await http().get('/exams/ready').set(as(adminA, A))).body.items.map((x: { student_id: string }) => x.student_id)).not.toContain(S1);
    await setProgress(S1, 20);
    const ready = (await http().get('/exams/ready').set(as(adminA, A)).expect(200)).body.items;
    expect(ready.find((x: { student_id: string }) => x.student_id === S1)).toMatchObject({ units_ready: 1, unit_juz: 1 });
    await http().get('/exams/ready').set(as(teacher.token, A)).expect(403);
  });

  it('saves a result once however many times the device sends it (scenario 3)', async () => {
    const r = result();
    const first = await http().post('/exams/results').set(as(examiner.token, A)).send(r).expect(201);
    expect(first.body).toMatchObject({ status: 'accepted', outcome: 'pass' });
    const again = await http().post('/exams/results').set(as(examiner.token, A)).send(r).expect(201);
    expect(again.body.status).toBe('duplicate');
    const { rows } = await admin.query(`SELECT count(*)::int AS n FROM exam_results WHERE id = $1`, [r.id]);
    expect(rows[0].n).toBe(1);
  });

  it('applies the pass mark, and rejects bad input', async () => {
    const low = await http().post('/exams/results').set(as(examiner.token, A)).send(result({ score: 69 })).expect(201);
    expect(low.body.outcome).toBe('retry');
    await http().post('/exams/results').set(as(examiner.token, A)).send(result({ score: 101 })).expect(422);
    await http().post('/exams/results').set(as(examiner.token, A)).send(result({ id: 'not-a-uuid' })).expect(422);
    await http().post('/exams/results').set(as(examiner.token, A)).send(result({ id: '11111111-1111-4111-8111-111111111111' })).expect(422); // not v7
    await http().post('/exams/results').set(as(examiner.token, A)).send(result({ to_ayah: 9999 })).expect(422);
    await http().post('/exams/results').set(as(examiner.token, A)).send(result({ from_surah: 114, to_surah: 78 })).expect(422);
  });

  it('refuses a result from someone who is not the examiner, or from the student\'s own teacher', async () => {
    await http().post('/exams/results').set(as(outsider.token, A)).send(result()).expect(403);
    await http().post('/exams/results').set(as(teacher.token, A)).send(result()).expect(403);
    await http().post('/exams/results').set(as(guardian.token, A)).send(result()).expect(403);
  });

  it('keeps the original when a result is corrected (scenario 4)', async () => {
    const orig = result({ score: 60 });
    await http().post('/exams/results').set(as(examiner.token, A)).send(orig).expect(201);
    const fix = result({ score: 75, corrects_result_id: orig.id });
    const r = await http().post('/exams/results').set(as(examiner.token, A)).send(fix).expect(201);
    expect(r.body.outcome).toBe('pass');
    const { rows } = await admin.query(`SELECT id, score FROM exam_results WHERE id = ANY($1)`, [[orig.id, fix.id]]);
    expect(rows).toHaveLength(2);
    expect(rows.find((x) => x.id === orig.id).score).toBe(60);
    // the original must be marked as superseded in the listing
    const list = (await http().get(`/exams/results?student_id=${S1}`).set(as(adminA, A)).expect(200)).body.items;
    expect(list.find((x: { id: string }) => x.id === orig.id).superseded_by).toBe(fix.id);
    expect(list.find((x: { id: string }) => x.id === fix.id).superseded_by).toBeNull();
    await http().post('/exams/results').set(as(examiner.token, A)).send(result({ corrects_result_id: uuidv7() })).expect(422); // unknown target
  });

  it('never lets the app user update or delete a result', async () => {
    const { rows } = await admin.query(`SELECT has_table_privilege('app_user','exam_results','UPDATE') AS u, has_table_privilege('app_user','exam_results','DELETE') AS d`);
    expect(rows[0]).toEqual({ u: false, d: false });
  });

  it('stops listing a student as ready once the unit is passed', async () => {
    const r = await http().get('/exams/ready').set(as(adminA, A)).expect(200);
    expect(r.body.items.map((x: { student_id: string }) => x.student_id)).not.toContain(S1); // 20 pages, one unit already passed
    await setProgress(S1, 60); // three units solid, two passed
    expect((await http().get('/exams/ready').set(as(adminA, A))).body.items.map((x: { student_id: string }) => x.student_id)).toContain(S1);
  });

  it('shows the admin the gap between the teacher\'s grades and the committee (FR-061a)', async () => {
    const mem = (await admin.query(`SELECT id FROM memberships WHERE user_id = $1 AND school_id = $2`, [teacher.id, A])).rows[0].id;
    for (const grade of [5, 5, 4]) {
      await admin.query(
        `INSERT INTO recitation_events (id, school_id, student_id, halaqa_id, teacher_membership_id, type, mushaf_edition_id, from_surah, from_ayah, to_surah, to_ayah, grade, recorded_at, device_id, app_version, schema_version)
         SELECT $1,$2,$3,$4,$5,'major_review', mushaf_edition_id, 78, 1, 78, 10, $6, now(), 'd', '1.0.0', 1 FROM schools WHERE id = $2`,
        [uuidv7(), A, S1, H1, mem, grade]);
    }
    const final = result({ score: 80 });
    await http().post('/exams/results').set(as(examiner.token, A)).send(final).expect(201);
    const gap = (await http().get('/exams/gap').set(as(adminA, A)).expect(200)).body.items;
    const row = gap.find((x: { result_id: string }) => x.result_id === final.id);
    expect(row.teacher_average).toBeCloseTo(93.33, 1); // (5+5+4)/3 x 20
    expect(row.committee_score).toBe(80);
    expect(row.gap).toBeCloseTo(13.33, 1);
    for (const t of [teacher.token, examiner.token, guardian.token]) await http().get('/exams/gap').set(as(t, A)).expect(403);
  });

  it('shows the guardian the result and no comparison (scenario 5)', async () => {
    const r = await http().get(`/guardian/children/${S1}/exams`).set(as(guardian.token, A)).expect(200);
    expect(r.body.items.length).toBeGreaterThan(0);
    expect(JSON.stringify(r.body)).not.toMatch(/gap|teacher_average/);
    await http().get(`/guardian/children/${studentB}/exams`).set(as(guardian.token, A)).expect(404);
  });

  it('isolates schools', async () => {
    await assign(studentB, examiner.id).expect(404);
    await http().get(`/exams/results?student_id=${S1}`).set(as(adminB, B)).expect(200).expect((r) => expect(r.body.items).toEqual([]));
    await http().post('/exams/results').set(as(adminB, B)).send(result({ student_id: S1 })).expect(404);
  });
});
