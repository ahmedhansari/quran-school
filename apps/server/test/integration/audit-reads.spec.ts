import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedStudent, seedUser } from '../helpers/app.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let school = '';
let userId = '';
let token = '';

describe('reading student data is audited (FR-091)', () => {
  beforeAll(async () => {
    app = await createApp();
    school = (await seedSchool(admin, 'S')).id;
    schools.push(school);
    const u = await seedUser(admin);
    userId = u.id; users.push(u.id);
    await seedMembership(admin, u.id, school, 'school_admin');
    await seedStudent(admin, school, 'طالب');
    token = (await request(app.getHttpServer()).post('/auth/login').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token;
  });
  afterAll(async () => {
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
  });

  it('listing students writes a student.read audit row for the caller and the school', async () => {
    await request(app.getHttpServer()).get('/students').set({ Authorization: `Bearer ${token}`, 'X-School-Id': school }).expect(200);
    const { rows } = await admin.query(`SELECT school_id FROM audit_log WHERE actor_user_id = $1 AND action = 'student.read'`, [userId]);
    expect(rows).toHaveLength(1);
    expect(rows[0].school_id).toBe(school);
  });
});
