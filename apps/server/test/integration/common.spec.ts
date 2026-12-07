import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { randomUUID } from 'node:crypto';
import {
  Controller, Get, NotFoundException, Param, Post, UseGuards,
  type INestApplication,
} from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { CommonModule } from '../../src/common/common.module.js';
import { PrismaModule } from '../../src/common/prisma/prisma.module.js';
import { SchoolScopeGuard } from '../../src/common/school-scope/school-scope.guard.js';
import { Audited } from '../../src/common/audit/audited.decorator.js';
import { AppError } from '../../src/common/errors/app-error.js';
import { adminPool, appPool } from '../helpers/db.js';
import { Module } from '@nestjs/common';

@Controller('probe')
class Probe {
  @Get('boom') boom() { throw new Error('secret internals'); }
  @Get('missing') missing() { throw new NotFoundException(); }
  @Get('disabled') disabled() { throw new AppError(403, 'FEATURE_DISABLED', 'module is off'); }
  @Get('ok') ok() { return { ok: true }; }
  @Post('validate') validate() {
    throw new AppError(422, 'VALIDATION_FAILED', 'bad input', [{ field: 'phone', issue: 'invalid' }]);
  }
  @Get('students/:id')
  @UseGuards(SchoolScopeGuard)
  @Audited('student.read')
  student(@Param('id') _id: string) { return { ok: true }; }
}

const ctx = (limits: { ip: number; user: number }) =>
  Test.createTestingModule({
    imports: [PrismaModule, CommonModule.forRoot({ ipLimit: limits.ip, userLimit: limits.user, minAppVersion: '1.2.0' })],
    controllers: [Probe],
  }).compile();

const admin = adminPool();
const school = randomUUID();
const actor = randomUUID();
let app: INestApplication;
const fakeAuth = (req: any, _res: any, next: () => void) => {
  const raw = req.header('x-test-user');
  req.user = raw ? JSON.parse(raw) : undefined;
  next();
};
const V = { 'X-App-Version': '1.2.0' };

describe('common infrastructure (T014-T017)', () => {
  beforeAll(async () => {
    const ed = randomUUID();
    await admin.query(`INSERT INTO mushaf_editions (id, code, riwayah, name) VALUES ($1, $2, 'qalun', 't')`, [ed, `c-${ed}`]);
    await admin.query(`INSERT INTO schools (id, name, mushaf_edition_id) VALUES ($1, 'audit-school', $2)`, [school, ed]);
    const mod = await ctx({ ip: 1000, user: 1000 });
    app = mod.createNestApplication();
    app.use(fakeAuth);
    await app.init();
  });
  afterAll(async () => {
    await app.close();
    await admin.query(`DELETE FROM audit_log WHERE actor_user_id = $1`, [actor]);
    await admin.query(`DELETE FROM schools WHERE id = $1`, [school]);
    await admin.end();
  });

  describe('T014 unified errors', () => {
    it('wraps a 404 in the standard envelope', async () => {
      const r = await request(app.getHttpServer()).get('/probe/missing').set(V).expect(404);
      expect(r.body).toEqual({ error: { code: 'NOT_FOUND', message: expect.any(String) } });
    });
    it('carries custom codes such as FEATURE_DISABLED', async () => {
      const r = await request(app.getHttpServer()).get('/probe/disabled').set(V).expect(403);
      expect(r.body.error).toMatchObject({ code: 'FEATURE_DISABLED' });
    });
    it('422 includes details[]', async () => {
      const r = await request(app.getHttpServer()).post('/probe/validate').set(V).expect(422);
      expect(r.body.error).toMatchObject({ code: 'VALIDATION_FAILED', details: [{ field: 'phone', issue: 'invalid' }] });
    });
    it('hides internals of unexpected errors', async () => {
      const r = await request(app.getHttpServer()).get('/probe/boom').set(V).expect(500);
      expect(JSON.stringify(r.body)).not.toContain('secret internals');
      expect(r.body.error.code).toBe('INTERNAL_ERROR');
    });
    it('unauthenticated and forbidden map to their codes', async () => {
      const r = await request(app.getHttpServer()).get('/probe/students/x').set(V).set('X-School-Id', school).expect(401);
      expect(r.body.error.code).toBe('UNAUTHENTICATED');
    });
  });

  describe('T015 app version', () => {
    it('accepts the minimum supported version and newer', async () => {
      await request(app.getHttpServer()).get('/probe/ok').set('X-App-Version', '1.2.0').expect(200);
      await request(app.getHttpServer()).get('/probe/ok').set('X-App-Version', '2.0.1').expect(200);
    });
    it('answers 426 APP_UPDATE_REQUIRED for older versions', async () => {
      const r = await request(app.getHttpServer()).get('/probe/ok').set('X-App-Version', '1.1.9').expect(426);
      expect(r.body.error.code).toBe('APP_UPDATE_REQUIRED');
    });
    it('a missing or malformed version counts as too old', async () => {
      await request(app.getHttpServer()).get('/probe/ok').expect(426);
      await request(app.getHttpServer()).get('/probe/ok').set('X-App-Version', 'abc').expect(426);
    });
  });

  describe('T016 audit log', () => {
    it('records who read what, in which school', async () => {
      const id = randomUUID();
      const user = JSON.stringify({ id: actor, isPlatformAdmin: false, memberships: [{ school_id: school, role: 'teacher' }] });
      await request(app.getHttpServer()).get(`/probe/students/${id}`)
        .set({ ...V, 'X-School-Id': school, 'X-Test-User': user, 'X-Device-Id': 'dev-1' }).expect(200);
      const { rows } = await admin.query(`SELECT * FROM audit_log WHERE actor_user_id = $1`, [actor]);
      expect(rows).toHaveLength(1);
      expect(rows[0]).toMatchObject({ school_id: school, action: 'student.read', entity_id: id, device_id: 'dev-1' });
    });
    it('app_user cannot update or delete audit rows (append-only)', async () => {
      const app_ = appPool();
      await expect(app_.query(`UPDATE audit_log SET action = 'x'`)).rejects.toThrow(/permission denied/);
      await expect(app_.query(`DELETE FROM audit_log`)).rejects.toThrow(/permission denied/);
      await app_.end();
    });
  });

  describe('T017 rate limiting', () => {
    it('answers 429 RATE_LIMITED once the per-IP limit is exceeded', async () => {
      const mod = await ctx({ ip: 3, user: 1000 });
      const a = mod.createNestApplication();
      await a.init();
      const codes: number[] = [];
      for (let i = 0; i < 5; i++) codes.push((await request(a.getHttpServer()).get('/probe/ok').set(V)).status);
      expect(codes).toEqual([200, 200, 200, 429, 429]);
      const r = await request(a.getHttpServer()).get('/probe/ok').set(V);
      expect(r.body.error.code).toBe('RATE_LIMITED');
      await a.close();
    });
    it('limits per user independently of the IP', async () => {
      const mod = await ctx({ ip: 1000, user: 2 });
      const a = mod.createNestApplication();
      a.use(fakeAuth);
      await a.init();
      const u = (id: string) => JSON.stringify({ id, isPlatformAdmin: false, memberships: [] });
      const call = (id: string) => request(a.getHttpServer()).get('/probe/ok').set(V).set('X-Test-User', u(id));
      const one = randomUUID();
      expect([(await call(one)).status, (await call(one)).status, (await call(one)).status]).toEqual([200, 200, 429]);
      expect((await call(randomUUID())).status).toBe(200);
      await a.close();
    });
  });
});
