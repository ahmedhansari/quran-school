import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';
import { uuidv7 } from '../helpers/uuid7.js';
import { seedMushaf } from '../../src/modules/mushaf/seed.js';
import { SchoolJobsService } from '../../src/modules/notifications/school-jobs.service.js';

process.env.MIN_SUPPORTED_APP_VERSION = '1.0.0';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A = '', edition = '';
let adminA = '', teacher = '', parent = '', other = '', parentId = '', H1 = '', S1 = '', S2 = '', S3 = '';

// 2026-12-20 is a Sunday; Tripoli is UTC+2.
const DAY = '2026-12-20';
const http = () => request(app.getHttpServer());
const as = (token: string, school = A) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school, 'X-App-Version': '1.2.0' });
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  const token = (await http().post('/auth/login').set('X-App-Version', '1.2.0').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token as string;
  return { id: u.id, token };
}
const attendance = (student: string, status: string, date = DAY) => ({
  entity: 'attendance', schema_version: 1,
  data: { id: uuidv7(), student_id: student, halaqa_id: H1, session_date: date, session_slot: 1, status, recorded_at: `${date}T06:00:00Z` },
});
const recitation = (student: string, type: string, grade: number, date = DAY) => ({
  entity: 'recitation', schema_version: 1,
  data: {
    id: uuidv7(), student_id: student, halaqa_id: H1, type, mushaf_edition_id: edition,
    from_surah: 1, from_ayah: 1, to_surah: 1, to_ayah: 7, grade, note: 'أحسنت', recorded_at: `${date}T06:3${type === 'new' ? 0 : 5}:00Z`,
  },
});
const push = async (events: object[]) => {
  const res = await http().post('/sync/push').set(as(teacher)).send({ device_id: 'dev-1', app_version: '1.2.0', events }).expect(201);
  expect(res.body.results.filter((r: { status: string }) => r.status === 'rejected')).toEqual([]);
};
const inbox = async () => (await http().get('/guardian/notifications').set(as(parent)).expect(200)).body.items as { id: string; kind: string; student_id: string; data: Record<string, unknown>; read_at: string | null }[];

describe('progress, notifications and the guardian portal (T224, T243, T250, T251)', () => {
  beforeAll(async () => {
    await seedMushaf(admin);
    app = await createApp();
    edition = (await admin.query(`SELECT id FROM mushaf_editions WHERE code = 'qalun-libya'`)).rows[0].id;
    for (const name of ['A', 'B']) {
      const s = await seedSchool(admin, name);
      await admin.query(`UPDATE schools SET mushaf_edition_id = $2 WHERE id = $1`, [s.id, edition]);
      schools.push(s.id);
      if (name === 'A') A = s.id;
    }
    adminA = (await member(A, 'school_admin')).token;
    const t = await member(A, 'teacher');
    teacher = t.token;
    const p = await member(A, 'guardian');
    parent = p.token; parentId = p.id;
    other = (await member(A, 'guardian')).token;
    const post = async (path: string, body: object) => (await http().post(path).set(as(adminA)).send(body).expect(201)).body;
    H1 = (await post('/halaqat', { name: 'Halaqa 1' })).id;
    await post(`/halaqat/${H1}/teachers`, { user_id: t.id });
    for (const name of ['One', 'Two', 'Three']) {
      const id = (await post('/students', { full_name: `Student ${name}`, gender: 'm' })).id as string;
      await post(`/halaqat/${H1}/enrollments`, { student_id: id });
      if (name === 'One') S1 = id; else if (name === 'Two') S2 = id; else S3 = id;
    }
    for (const s of [S1, S2]) {
      await admin.query(`INSERT INTO guardian_links (guardian_user_id, student_id, school_id) VALUES ($1,$2,$3)`, [parentId, s, A]);
    }
    await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'guardian_portal',true)`, [A]);
    await push([
      attendance(S1, 'absent'),
      attendance(S2, 'present'),
      attendance(S3, 'absent'),
      recitation(S2, 'new', 5),
      recitation(S2, 'minor_review', 4),
    ]);
  });
  afterAll(async () => {
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
    delete process.env.MIN_SUPPORTED_APP_VERSION;
  });

  it('a push updates the progress of its students', async () => {
    const row = (await admin.query(`SELECT total_pages_memorized::float AS total, solid_pages::float AS solid, last_new_ayah FROM student_progress WHERE student_id = $1`, [S2])).rows[0];
    expect(row).toEqual({ total: 1, solid: 1, last_new_ayah: 7 });
  });

  it('an absence reaches the guardian once, even when sent again', async () => {
    await push([attendance(S1, 'absent')]);
    const items = await inbox();
    expect(items.map((i) => [i.kind, i.student_id])).toEqual([['absence', S1]]);
    expect(items[0].data).toMatchObject({ student_name: 'Student One', date: DAY });
    await http().post(`/guardian/notifications/${items[0].id}/read`).set(as(parent)).expect(201);
    expect((await inbox())[0].read_at).not.toBeNull();
    await http().post(`/guardian/notifications/${items[0].id}/read`).set(as(other)).expect(404);
  });

  it('a guardian sees their own children only', async () => {
    const res = await http().get('/guardian/children').set(as(parent)).expect(200);
    expect(res.body.items.map((c: { id: string }) => c.id).sort()).toEqual([S1, S2].sort());
    await http().get(`/guardian/children/${S3}/timeline`).set(as(parent)).expect(404);
    await http().get(`/guardian/children/${S3}/progress`).set(as(parent)).expect(404);
    await http().get(`/guardian/children/${S1}/timeline`).set(as(other)).expect(404);
    await http().get('/guardian/children').set(as(teacher)).expect(403);
  });

  it('the timeline and progress carry no comparison with others', async () => {
    const { body } = await http().get(`/guardian/children/${S2}/timeline`).set(as(parent)).expect(200);
    expect(body.days).toEqual([{
      date: DAY,
      attendance: [{ slot: 1, status: 'present' }],
      recitations: [
        expect.objectContaining({ type: 'new', grade: 5, from_surah: 1, from_ayah: 1, to_surah: 1, to_ayah: 7, from_surah_name: 'الفاتحة', note: 'أحسنت' }),
        expect.objectContaining({ type: 'minor_review', grade: 4 }),
      ],
    }]);
    const progress = (await http().get(`/guardian/children/${S2}/progress`).set(as(parent)).expect(200)).body;
    expect(progress).toMatchObject({ total_pages: 1, solid_pages: 1 });
    expect(progress.weeks.at(-1)).toMatchObject({ total_pages: 1, solid_pages: 1 });
    expect(JSON.stringify([body, progress])).not.toMatch(/rank|average|Student One/i);
  });

  it('the daily summary is made once, after the school time, and obeys the preference', async () => {
    const jobs = app.get(SchoolJobsService);
    const summaries = async () => (await inbox()).filter((i) => i.kind !== 'absence');
    await jobs.run(new Date(`${DAY}T15:00:00Z`), [A]); // 17:00 in Tripoli
    expect(await summaries()).toEqual([]);
    await jobs.run(new Date(`${DAY}T16:05:00Z`), [A]);
    await jobs.run(new Date(`${DAY}T16:20:00Z`), [A]);
    const daily = await summaries();
    expect(daily.map((i) => i.student_id).sort()).toEqual([S1, S2].sort());
    expect(daily.find((i) => i.student_id === S2)!.data).toMatchObject({ present: 1, absent: 0, recitations: 2 });
    await http().put('/guardian/notification-prefs').set(as(parent)).send({ frequency: 'sometimes' }).expect(422);
    await http().put('/guardian/notification-prefs').set(as(parent)).send({ frequency: 'weekly' }).expect(200);
    expect((await http().get('/guardian/notification-prefs').set(as(parent)).expect(200)).body).toEqual({ frequency: 'weekly' });
  });

  it('the weekly summary comes on the school day (Saturday by default) at 18:00', async () => {
    const jobs = app.get(SchoolJobsService);
    await jobs.run(new Date('2026-12-25T16:05:00Z'), [A]); // Friday
    expect((await inbox()).filter((i) => i.kind === 'weekly')).toEqual([]);
    await jobs.run(new Date('2026-12-26T16:05:00Z'), [A]);
    const weekly = (await inbox()).filter((i) => i.kind === 'weekly');
    expect(weekly.map((i) => i.student_id).sort()).toEqual([S1, S2].sort());
    expect(weekly.find((i) => i.student_id === S2)!.data).toMatchObject({ present: 1, recitations: 2 });
  });

  it('nothing is served while the module is switched off', async () => {
    await admin.query(`UPDATE feature_flags SET enabled = false WHERE school_id = $1`, [A]);
    const res = await http().get('/guardian/children').set(as(parent)).expect(403);
    expect(res.body.error?.code ?? res.body.code).toBe('FEATURE_DISABLED');
    await admin.query(`UPDATE feature_flags SET enabled = true WHERE school_id = $1`, [A]);
  });
});
