import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';
import { uuidv7 } from '../helpers/uuid7.js';
import { seedMushaf } from '../../src/modules/mushaf/seed.js';
import { SchoolJobsService } from '../../src/modules/notifications/school-jobs.service.js';
import { addDays, localTime } from '../../src/modules/notifications/local-time.js';

process.env.MIN_SUPPORTED_APP_VERSION = '1.0.0';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A = '', edition = '', adminA = '', teacher = '', teacherId = '', guardian = '', H1 = '', H2 = '', S1 = '', S2 = '', S3 = '';

const today = localTime(new Date(), 'Africa/Tripoli').date;
const day = (ago: number) => addDays(today, -ago);
const http = () => request(app.getHttpServer());
const as = (token: string, school = A) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school, 'X-App-Version': '1.2.0' });
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  const token = (await http().post('/auth/login').set('X-App-Version', '1.2.0').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token as string;
  return { id: u.id, token };
}
const attendance = (student: string, halaqa: string, status: string, ago: number) => ({
  entity: 'attendance', schema_version: 1,
  data: { id: uuidv7(), student_id: student, halaqa_id: halaqa, session_date: day(ago), session_slot: 1, status, recorded_at: `${day(ago)}T06:00:00Z` },
});
const recitation = (student: string, halaqa: string, type: string, grade: number, ago: number) => ({
  entity: 'recitation', schema_version: 1,
  data: {
    id: uuidv7(), student_id: student, halaqa_id: halaqa, type, mushaf_edition_id: edition,
    from_surah: 1, from_ayah: 1, to_surah: 1, to_ayah: 7, grade, recorded_at: `${day(ago)}T09:00:00Z`,
  },
});
const get = async (query = '', token = adminA) => (await http().get(`/schools/${A}/dashboard${query}`).set(as(token)).expect(200)).body;

describe('halaqa and teacher reports (FR-072, spec 003 module 2)', () => {
  beforeAll(async () => {
    await seedMushaf(admin);
    app = await createApp();
    edition = (await admin.query(`SELECT id FROM mushaf_editions WHERE code = 'qalun-libya'`)).rows[0].id;
    const s = await seedSchool(admin, 'A');
    A = s.id;
    schools.push(A);
    await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'reports',true)`, [A]);
    await admin.query(`UPDATE schools SET mushaf_edition_id = $2 WHERE id = $1`, [A, edition]);
    adminA = (await member(A, 'school_admin')).token;
    const t = await member(A, 'teacher');
    teacher = t.token;
    teacherId = t.id;
    guardian = (await member(A, 'guardian')).token;
    const post = async (path: string, body: object) => (await http().post(path).set(as(adminA)).send(body).expect(201)).body;
    H1 = (await post('/halaqat', { name: 'Halaqa 1' })).id;
    H2 = (await post('/halaqat', { name: 'Halaqa 2' })).id;
    for (const h of [H1, H2]) await post(`/halaqat/${h}/teachers`, { user_id: t.id });
    const enroll = async (name: string, halaqa: string) => {
      const id = (await post('/students', { full_name: name, gender: 'm' })).id as string;
      await post(`/halaqat/${halaqa}/enrollments`, { student_id: id });
      return id;
    };
    S1 = await enroll('One', H1);
    S2 = await enroll('Two', H1);
    S3 = await enroll('Three', H2);
    const res = await http().post('/sync/push').set(as(teacher)).send({
      device_id: 'dev-1', app_version: '1.2.0',
      events: [
        // Attendance in range: 3 attended of 4 counted (excused is not counted).
        attendance(S1, H1, 'present', 1), attendance(S2, H1, 'late', 1), attendance(S3, H2, 'absent', 1),
        attendance(S3, H2, 'present', 2), attendance(S1, H1, 'excused', 2),
        // One new page (al-Fatiha) by S1; a weak new passage does not count. Older than 7 days: only in 30d.
        recitation(S1, H1, 'new', 5, 1), recitation(S2, H1, 'new', 1, 1), recitation(S3, H2, 'new', 4, 10),
        // Reviews: 1 of 2 successful.
        { ...recitation(S1, H1, 'minor_review', 5, 1), data: { ...recitation(S1, H1, 'minor_review', 5, 1).data, recorded_at: `${day(1)}T10:00:00Z` } }, recitation(S2, H1, 'minor_review', 2, 1),
        // Three weak recitations in a row make S2 struggle.
        recitation(S2, H1, 'new', 2, 0),
      ],
    }).expect(201);
    expect(res.body.results.filter((r: { status: string }) => r.status !== 'accepted')).toEqual([]);
  });
  afterAll(async () => {
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
    delete process.env.MIN_SUPPORTED_APP_VERSION;
  });

  const report = (path: string, token = adminA, school = A) => http().get(`/reports/${path}`).set(as(token, school));

  it('is off until the school switches the feature on', async () => {
    await admin.query(`UPDATE feature_flags SET enabled = false WHERE school_id = $1 AND feature = 'reports'`, [A]);
    await report(`halaqa/${H1}?from=${day(6)}&to=${today}`).expect(403);
    await admin.query(`UPDATE feature_flags SET enabled = true WHERE school_id = $1 AND feature = 'reports'`, [A]);
  });

  it('gives a halaqa report whose numbers match the dashboard (scenario 1)', async () => {
    const dash = (await http().get(`/schools/${A}/dashboard?range=7d&halaqa_id=${H1}`).set(as(adminA)).expect(200)).body;
    const r = (await report(`halaqa/${H1}?from=${day(6)}&to=${today}`).expect(200)).body;
    expect(r).toMatchObject({
      halaqa_id: H1, halaqa_name: 'Halaqa 1', from: day(6), to: today,
      attendance_rate: dash.attendance_rate, new_pages: dash.new_pages, solid_pages: dash.solid_pages,
      review_success_rate: dash.review_success_rate, struggling_count: dash.struggling_count,
    });
    expect(r.struggling).toEqual([{ student_id: S2, name: 'Two', reasons: ['low_grades'] }]);
    expect(r.students.map((s: { name: string }) => s.name)).toEqual(['One', 'Two']);
  });

  it('validates the period', async () => {
    await report(`halaqa/${H1}`).expect(422);
    await report(`halaqa/${H1}?from=2026-02-30&to=${today}`).expect(422);
    await report(`halaqa/${H1}?from=${today}&to=${day(3)}`).expect(422);
    await report(`halaqa/${H1}?from=${day(400)}&to=${today}`).expect(422); // longer than a year
    await report(`halaqa/${uuidv7()}?from=${day(6)}&to=${today}`).expect(404);
  });

  it('gives a teacher report with the share of study days recorded (scenario 2), and no ranking (FR-072b)', async () => {
    const r = (await report(`teacher/${teacherId}?from=${day(6)}&to=${today}`).expect(200)).body;
    expect(r.teacher_user_id).toBe(teacherId);
    expect(r.halaqat.map((h: { halaqa_name: string }) => h.halaqa_name)).toEqual(['Halaqa 1', 'Halaqa 2']);
    // Days (inside the period and the study week) on which this teacher recorded any recitation.
    const studyDays = [...Array(7).keys()].map((i) => day(6 - i)).filter((d) => [0, 1, 2, 3, 4].includes(new Date(`${d}T00:00:00Z`).getUTCDay()));
    const recorded = new Set((await admin.query(`SELECT to_char(recorded_at AT TIME ZONE 'Africa/Tripoli','YYYY-MM-DD') AS d FROM recitation_events WHERE school_id = $1`, [A])).rows.map((x) => x.d));
    expect(r.study_days).toBe(studyDays.length);
    expect(r.recorded_days).toBe(studyDays.filter((d) => recorded.has(d)).length);
    expect(r.recorded_ratio).toBeCloseTo(r.recorded_days / r.study_days, 4);
    expect(JSON.stringify(r)).not.toMatch(/rank|best|worst/);
    await report(`teacher/${uuidv7()}?from=${day(6)}&to=${today}`).expect(404);
  });

  it('refuses teachers and guardians (scenario 3)', async () => {
    for (const t of [teacher, guardian]) {
      await report(`halaqa/${H1}?from=${day(6)}&to=${today}`, t).expect(403);
      await report(`teacher/${teacherId}?from=${day(6)}&to=${today}`, t).expect(403);
    }
  });

  it('keeps a supervisor to the halaqat granted to them (FR-072a)', async () => {
    const sup = await member(A, 'supervisor');
    await report(`halaqa/${H1}?from=${day(6)}&to=${today}`, sup.token).expect(404);
    const supUser = (await admin.query(`SELECT id FROM memberships WHERE user_id = $1`, [sup.id])).rows[0].id;
    await admin.query(`INSERT INTO access_grants (school_id, membership_id, scope_type, scope_id, granted_by) VALUES ($1,$2,'halaqa',$3,$4)`, [A, supUser, H1, sup.id]);
    await report(`halaqa/${H1}?from=${day(6)}&to=${today}`, sup.token).expect(200);
    await report(`halaqa/${H2}?from=${day(6)}&to=${today}`, sup.token).expect(404);
  });
});
