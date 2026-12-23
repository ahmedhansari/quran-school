import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';
import { seedMushaf } from '../../src/modules/mushaf/seed.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let school = '', token = '';

// T265 / SC-015: 1,000 students and six months of daily events.
describe('dashboard speed (T265)', () => {
  beforeAll(async () => {
    await seedMushaf(admin);
    app = await createApp();
    const edition = (await admin.query(`SELECT id FROM mushaf_editions WHERE code = 'qalun-libya'`)).rows[0].id;
    school = (await seedSchool(admin, 'big')).id;
    schools.push(school);
    await admin.query(`UPDATE schools SET mushaf_edition_id = $2 WHERE id = $1`, [school, edition]);
    const u = await seedUser(admin);
    users.push(u.id);
    await seedMembership(admin, u.id, school, 'school_admin');
    token = (await request(app.getHttpServer()).post('/auth/login').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token;

    await admin.query(`INSERT INTO halaqat (id, school_id, name, schedule) SELECT gen_random_uuid(), $1, 'h' || i, '[]' FROM generate_series(1,50) i`, [school]);
    await admin.query(
      `INSERT INTO students (id, school_id, global_student_id, full_name, gender)
       SELECT gen_random_uuid(), $1, gen_random_uuid(), 's' || i, 'm' FROM generate_series(1,1000) i`, [school]);
    await admin.query(
      `WITH s AS (SELECT id, row_number() OVER () n FROM students WHERE school_id = $1),
            h AS (SELECT id, row_number() OVER () n FROM halaqat WHERE school_id = $1)
       INSERT INTO enrollments (id, school_id, student_id, halaqa_id, from_date)
       SELECT gen_random_uuid(), $1, s.id, h.id, current_date - 200 FROM s JOIN h ON h.n = 1 + s.n % 50`, [school]);
    // 130 study days each: one recitation and one roll call per student per day.
    await admin.query(
      `INSERT INTO recitation_events (id, school_id, student_id, halaqa_id, teacher_membership_id, type, mushaf_edition_id, from_surah, from_ayah, to_surah, to_ayah, grade, recorded_at, device_id, app_version, schema_version)
       SELECT gen_random_uuid(), $1, e.student_id, e.halaqa_id, gen_random_uuid(), (CASE d % 3 WHEN 0 THEN 'new' ELSE 'minor_review' END)::recitation_type, $2, 2, 1, 2, 5, 1 + d % 5, now() - (d || ' days')::interval, 'p', '1.0.0', 1
         FROM enrollments e, generate_series(0,129) d WHERE e.school_id = $1`, [school, edition]);
    await admin.query(
      `INSERT INTO attendance_events (id, school_id, student_id, halaqa_id, session_date, status, recorded_at, device_id, app_version)
       SELECT gen_random_uuid(), $1, e.student_id, e.halaqa_id, current_date - d, 'present', now(), 'p', '1.0.0'
         FROM enrollments e, generate_series(0,129) d WHERE e.school_id = $1`, [school]);
    await admin.query('ANALYZE recitation_events, attendance_events, students, enrollments');
  }, 300_000);
  afterAll(async () => {
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
  }, 120_000);

  it('opens 30 days in under two seconds', async () => {
    const started = performance.now();
    const res = await request(app.getHttpServer()).get(`/schools/${school}/dashboard?range=30d`).set({ Authorization: `Bearer ${token}`, 'X-School-Id': school }).expect(200);
    const ms = performance.now() - started;
    console.log(`dashboard: ${Math.round(ms)} ms`);
    expect(res.body.halaqat).toHaveLength(50);
    expect(res.body.attendance_rate).toBe(1);
    expect(ms).toBeLessThan(2000);
  }, 30_000);
});
