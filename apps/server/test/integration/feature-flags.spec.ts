import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { Controller, Get, UseGuards, type INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { CommonModule } from '../../src/common/common.module.js';
import { PrismaModule } from '../../src/common/prisma/prisma.module.js';
import { SchoolScopeGuard } from '../../src/common/school-scope/school-scope.guard.js';
import { AuthModule } from '../../src/modules/auth/auth.module.js';
import { RolesGuard } from '../../src/modules/auth/roles.guard.js';
import { FeatureFlagsModule } from '../../src/modules/feature-flags/feature-flags.module.js';
import { RequireFeature } from '../../src/modules/feature-flags/require-feature.decorator.js';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, seedMembership, seedSchool, seedUser } from '../helpers/app.js';

@Controller('probe')
@UseGuards(SchoolScopeGuard, RolesGuard)
class Probe {
  @Get('exams')
  @RequireFeature('exams')
  exams() {
    return { ok: true };
  }
  @Get('open')
  open() {
    return { ok: true };
  }
}

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A: { id: string };
let B: { id: string };
let platform: string;
let adminA: string;

const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school });
const tokenFor = async (phone: string) => (await http().post('/auth/login').send({ phone, password: PASSWORD }).expect(201)).body.access_token as string;
const setFlag = (school: string, feature: string, enabled: boolean, token = platform) =>
  http().put(`/schools/${school}/features/${feature}`).set({ Authorization: `Bearer ${token}` }).send({ enabled });

describe('feature flags (T080, T081)', () => {
  beforeAll(async () => {
    const mod = await Test.createTestingModule({
      imports: [PrismaModule, AuthModule, FeatureFlagsModule, CommonModule.forRoot({ ipLimit: 1e6, userLimit: 1e6 })],
      controllers: [Probe],
    }).compile();
    app = mod.createNestApplication();
    await app.init();
    A = await seedSchool(admin, 'A');
    B = await seedSchool(admin, 'B');
    schools.push(A.id, B.id);
    const p = await seedUser(admin, { platformAdmin: true });
    const a = await seedUser(admin);
    users.push(p.id, a.id);
    await seedMembership(admin, a.id, A.id, 'school_admin');
    platform = await tokenFor(p.phone);
    adminA = await tokenFor(a.phone);
    // the same person also administers B, to prove flags are per school
    await seedMembership(admin, a.id, B.id, 'school_admin');
  });
  afterAll(async () => {
    await app.close();
    await cleanup(admin, { users, schools });
    await admin.end();
  });

  it('a module is off by default: 403 FEATURE_DISABLED, while core routes keep working', async () => {
    const r = await http().get('/probe/exams').set(as(adminA, A.id)).expect(403);
    expect(r.body.error.code).toBe('FEATURE_DISABLED');
    await http().get('/probe/open').set(as(adminA, A.id)).expect(200);
  });

  it('enabling it for school A opens it there only, and disabling closes it at once', async () => {
    await setFlag(A.id, 'exams', true).expect(200);
    await http().get('/probe/exams').set(as(adminA, A.id)).expect(200);
    const other = await http().get('/probe/exams').set(as(adminA, B.id)).expect(403);
    expect(other.body.error.code).toBe('FEATURE_DISABLED');

    await setFlag(A.id, 'exams', false).expect(200);
    await http().get('/probe/exams').set(as(adminA, A.id)).expect(403);
  });

  it('only a platform admin sets flags; unknown features and schools are refused', async () => {
    await setFlag(A.id, 'exams', true, adminA).expect(403);
    await setFlag(A.id, 'made_up', true).expect(422);
    await setFlag('00000000-0000-4000-8000-000000000000', 'exams', true).expect(404);
    await http().put(`/schools/${A.id}/features/exams`).send({ enabled: true }).expect(401);
    await http().put(`/schools/${A.id}/features/exams`).set({ Authorization: `Bearer ${platform}` }).send({ enabled: 'yes' }).expect(422);
  });

  it('shows up in /me/features and in the audit log', async () => {
    await setFlag(A.id, 'fees', true).expect(200);
    const me = await http().get('/me/features').set({ Authorization: `Bearer ${adminA}` }).expect(200);
    expect(me.body[A.id].fees).toBe(true);
    expect(me.body[B.id]?.fees).toBeUndefined();
    const log = await admin.query(`SELECT count(*)::int AS n FROM audit_log WHERE school_id = $1 AND action = 'school.feature_set'`, [A.id]);
    expect(log.rows[0].n).toBeGreaterThanOrEqual(1);
  });
});
