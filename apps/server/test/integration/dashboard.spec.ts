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
let A = '', edition = '', adminA = '', teacher = '', guardian = '', H1 = '', H2 = '', S1 = '', S2 = '', S3 = '';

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

describe('school dashboard (T260, T261, T262)', () => {
  beforeAll(async () => {
    await seedMushaf(admin);
    app = await createApp();
    edition = (await admin.query(`SELECT id FROM mushaf_editions WHERE code = 'qalun-libya'`)).rows[0].id;
    const s = await seedSchool(admin, 'A');
    A = s.id;
    schools.push(A);
    await admin.query(`UPDATE schools SET mushaf_edition_id = $2 WHERE id = $1`, [A, edition]);
    adminA = (await member(A, 'school_admin')).token;
    const t = await member(A, 'teacher');
    teacher = t.token;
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

  it('the five indicators match a manual count over 7 and 30 days', async () => {
    const week = await get('?range=7d');
    expect(week).toMatchObject({ range: '7d', from: day(6), to: today, attendance_rate: 0.75, new_pages: 1, solid_pages: 1, review_success_rate: 0.5 });
    expect(week.struggling).toEqual([{ student_id: S2, name: 'Two', halaqa_name: 'Halaqa 1', reasons: ['low_grades'] }]);
    expect(week.halaqat.map((h: { name: string; new_pages: number; struggling_count: number }) => [h.name, h.new_pages, h.struggling_count])).toEqual([['Halaqa 1', 1, 1], ['Halaqa 2', 0, 0]]);
    expect((await get('?range=30d')).new_pages).toBe(2);
  });

  it('can be narrowed to one halaqa', async () => {
    const one = await get(`?range=7d&halaqa_id=${H2}`);
    expect(one).toMatchObject({ attendance_rate: 0.5, new_pages: 0, review_success_rate: null, struggling: [] });
    expect(one.halaqat).toHaveLength(1);
    await http().get(`/schools/${A}/dashboard?halaqa_id=${uuidv7()}`).set(as(adminA)).expect(404);
  });

  it('is for the school leadership only, and only for the school in the header', async () => {
    await http().get(`/schools/${A}/dashboard`).set(as(teacher)).expect(403);
    await http().get(`/schools/${A}/dashboard`).set(as(guardian)).expect(403);
    await http().get(`/schools/${uuidv7()}/dashboard`).set(as(adminA)).expect(404);
    await http().get(`/schools/${A}/dashboard?range=1y`).set(as(adminA)).expect(422);
  });

  it('gives the data of a student report (T264)', async () => {
    const { body } = await http().get(`/students/${S1}/report`).set(as(adminA)).expect(200);
    expect(body).toMatchObject({
      school_name: expect.any(String), student_name: 'One', halaqa_name: 'Halaqa 1', from: day(29), to: today,
      total_pages: 1, solid_pages: 1, attendance: { present: 1, absent: 0, late: 0, excused: 1 },
    });
    expect(body.recitations.map((r: { type: string; from_surah_name: string }) => [r.type, r.from_surah_name])).toEqual([['new', 'الفاتحة'], ['minor_review', 'الفاتحة']]);
    await http().get(`/students/${S1}/report`).set(as(teacher)).expect(200);
    await http().get(`/students/${S1}/report`).set(as(guardian)).expect(403);
    await http().get(`/students/${uuidv7()}/report`).set(as(adminA)).expect(404);
  });

  it('the nightly job writes yesterday once, and the curve reads it', async () => {
    const jobs = app.get(SchoolJobsService);
    const night = new Date(`${today}T00:30:00Z`); // 02:30 in Tripoli
    await jobs.run(night, [A]);
    await jobs.run(night, [A]);
    const rows = (await admin.query(`SELECT halaqa_id, attendance_rate::float AS rate, new_pages::float AS pages FROM daily_school_stats WHERE school_id = $1 AND stat_date = $2`, [A, day(1)])).rows;
    expect(rows).toHaveLength(3);
    expect(rows.find((r) => r.halaqa_id === null)).toMatchObject({ pages: 1 });
    expect((await get('?range=7d')).curve).toEqual([expect.objectContaining({ date: day(1), new_pages: 1 })]);
  });
});
