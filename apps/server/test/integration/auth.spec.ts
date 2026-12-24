import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser, uniquePhone } from '../helpers/app.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
const V = { 'X-Device-Id': 'dev-1' };

const login = (phone: string, password = PASSWORD) =>
  request(app.getHttpServer()).post('/auth/login').set(V).send({ phone, password });

beforeAll(async () => {
  app = await createApp();
});
afterAll(async () => {
  await app.close();
  await cleanup(admin, { users, schools });
  await admin.end();
});

describe('auth: login, refresh, logout (T030)', () => {

  it('logs in with phone + password and returns tokens, user and memberships', async () => {
    const school = await seedSchool(admin, 'Al-Tawheed');
    schools.push(school.id);
    const u = await seedUser(admin, { name: 'Teacher One' });
    users.push(u.id);
    await seedMembership(admin, u.id, school.id, 'teacher');

    const r = await login(u.phone).expect(201);
    expect(r.body.access_token).toEqual(expect.any(String));
    expect(r.body.refresh_token).toEqual(expect.any(String));
    expect(r.body.user).toMatchObject({ id: u.id, display_name: 'Teacher One', phone: u.phone });
    expect(r.body.user.password_hash).toBeUndefined();
    expect(r.body.memberships).toEqual([{ school_id: school.id, school_name: 'Al-Tawheed', role: 'teacher' }]);
  });

  it('accepts local phone formats (09x…) and Arabic digits', async () => {
    const u = await seedUser(admin, { phone: '+218912345601' });
    users.push(u.id);
    await login('0912345601').expect(201);
    await login('٠٩١٢٣٤٥٦٠١').expect(201);
  });

  it('access token lives 15 minutes', async () => {
    const u = await seedUser(admin);
    users.push(u.id);
    const r = await login(u.phone).expect(201);
    const payload = JSON.parse(Buffer.from(r.body.access_token.split('.')[1], 'base64url').toString());
    expect(payload.exp - payload.iat).toBe(15 * 60);
    expect(payload.sub).toBe(u.id);
  });

  it('wrong password and unknown phone give the same 401 (no user enumeration)', async () => {
    const u = await seedUser(admin);
    users.push(u.id);
    const bad = await login(u.phone, 'wrong-password-1').expect(401);
    const none = await login(uniquePhone(), 'whatever-123').expect(401);
    expect(bad.body).toEqual(none.body);
    expect(bad.body.error.code).toBe('UNAUTHENTICATED');
  });

  it('locks after 5 failures in 15 minutes, even for the right password', async () => {
    const u = await seedUser(admin);
    users.push(u.id);
    for (let i = 0; i < 5; i++) await login(u.phone, 'wrong-password-1').expect(401);
    const r = await login(u.phone).expect(429);
    expect(r.body.error.code).toBe('RATE_LIMITED');
  });

  it('rotates refresh tokens: the old one stops working', async () => {
    const u = await seedUser(admin);
    users.push(u.id);
    const first = (await login(u.phone).expect(201)).body;
    const second = (await request(app.getHttpServer()).post('/auth/refresh').set(V).send({ refresh_token: first.refresh_token }).expect(201)).body;
    expect(second.refresh_token).not.toBe(first.refresh_token);
    expect(second.access_token).toEqual(expect.any(String));
  });

  it('reusing a rotated refresh token revokes every session of the user (theft detection)', async () => {
    const u = await seedUser(admin);
    users.push(u.id);
    const first = (await login(u.phone).expect(201)).body;
    const second = (await request(app.getHttpServer()).post('/auth/refresh').send({ refresh_token: first.refresh_token }).expect(201)).body;
    await request(app.getHttpServer()).post('/auth/refresh').send({ refresh_token: first.refresh_token }).expect(401);
    // the legitimate newer token is now dead too
    await request(app.getHttpServer()).post('/auth/refresh').send({ refresh_token: second.refresh_token }).expect(401);
  });

  it('logout revokes the refresh token', async () => {
    const u = await seedUser(admin);
    users.push(u.id);
    const t = (await login(u.phone).expect(201)).body;
    await request(app.getHttpServer()).post('/auth/logout').send({ refresh_token: t.refresh_token }).expect(204);
    await request(app.getHttpServer()).post('/auth/refresh').send({ refresh_token: t.refresh_token }).expect(401);
  });

  it('rejects malformed bodies with 422 VALIDATION_FAILED', async () => {
    const r = await request(app.getHttpServer()).post('/auth/login').send({ phone: 123 }).expect(422);
    expect(r.body.error.code).toBe('VALIDATION_FAILED');
  });

  it('GET /me needs a valid access token', async () => {
    await request(app.getHttpServer()).get('/me').expect(401);
    await request(app.getHttpServer()).get('/me').set('Authorization', 'Bearer garbage').expect(401);
  });
});

describe('GET /me and /me/features (T034)', () => {
  it('returns the user with their memberships and per-school feature flags', async () => {
    const a = await seedSchool(admin, 'A');
    const b = await seedSchool(admin, 'B');
    schools.push(a.id, b.id);
    const u = await seedUser(admin, { name: 'Dual Role' });
    users.push(u.id);
    await seedMembership(admin, u.id, a.id, 'teacher');
    await seedMembership(admin, u.id, b.id, 'guardian');
    await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'exams',true),($2,'exams',false),($2,'fees',true)`, [a.id, b.id]);

    const { access_token } = (await login(u.phone).expect(201)).body;
    const auth = { Authorization: `Bearer ${access_token}` };

    const me = await request(app.getHttpServer()).get('/me').set(auth).expect(200);
    expect(me.body.user).toMatchObject({ id: u.id, display_name: 'Dual Role' });
    expect(me.body.memberships).toHaveLength(2);

    const feats = await request(app.getHttpServer()).get('/me/features').set(auth).expect(200);
    expect(feats.body).toEqual({ [a.id]: { daily_record_v1: true, exams: true }, [b.id]: { daily_record_v1: true, exams: false, fees: true } });
  });

  it('lists the organisations the user supervises, and only those', async () => {
    const u = await seedUser(admin, { name: 'Org Supervisor' });
    users.push(u.id);
    const mine = (await admin.query(`INSERT INTO organizations (name) VALUES ('Mine') RETURNING id`)).rows[0].id;
    const other = (await admin.query(`INSERT INTO organizations (name) VALUES ('Other') RETURNING id`)).rows[0].id;
    await admin.query(`INSERT INTO org_memberships (user_id, organization_id) VALUES ($1,$2)`, [u.id, mine]);
    try {
      const { access_token } = (await login(u.phone).expect(201)).body;
      const me = await request(app.getHttpServer()).get('/me').set({ Authorization: `Bearer ${access_token}` }).expect(200);
      expect(me.body.organizations).toEqual([{ id: mine, name: 'Mine' }]);
      const again = (await login(u.phone).expect(201)).body;
      expect(again.organizations).toEqual([{ id: mine, name: 'Mine' }]);
      expect(JSON.stringify(me.body)).not.toContain(other);
    } finally {
      await admin.query(`DELETE FROM org_memberships WHERE user_id = $1`, [u.id]);
      await admin.query(`DELETE FROM organizations WHERE id = ANY($1)`, [[mine, other]]);
    }
  });

  it('never shows flags of schools the user does not belong to', async () => {
    const mine = await seedSchool(admin, 'mine');
    const other = await seedSchool(admin, 'other');
    schools.push(mine.id, other.id);
    const u = await seedUser(admin);
    users.push(u.id);
    await seedMembership(admin, u.id, mine.id, 'teacher');
    await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'secret',true)`, [other.id]);
    const { access_token } = (await login(u.phone).expect(201)).body;
    const feats = await request(app.getHttpServer()).get('/me/features').set('Authorization', `Bearer ${access_token}`).expect(200);
    expect(Object.keys(feats.body)).toEqual([mine.id]);
  });
});
