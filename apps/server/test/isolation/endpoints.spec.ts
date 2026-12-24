import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { RequestMethod, type INestApplication } from '@nestjs/common';
import { GUARDS_METADATA, METHOD_METADATA, PATH_METADATA } from '@nestjs/common/constants.js';
import { ModulesContainer } from '@nestjs/core';
import { randomUUID } from 'node:crypto';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';
import { IS_PUBLIC } from '../../src/modules/auth/public.decorator.js';
import { PlatformAdminGuard } from '../../src/modules/auth/platform-admin.guard.js';
import { SchoolScopeGuard } from '../../src/common/school-scope/school-scope.guard.js';

/**
 * T018. Walks every route the app really registers and proves its tenant protection.
 * A new endpoint without a guard fails here; a deliberately open one must be listed below and reviewed.
 */
const PUBLIC_ALLOWLIST = new Set([
  'POST /auth/login', 'POST /auth/refresh', 'POST /auth/logout',
  'POST /auth/link-code/redeem', 'POST /auth/setup-code/redeem',
  'GET /health', // uptime monitors: up/down only, no data
  'GET /exports/:id/download', // signed link: the HMAC is the credential
]);

/** Routes with a JWT only (no X-School-Id): the service must scope them itself. 'self' = returns only the caller's own data; 'by-id' = foreign or unknown ids must be 404. */
const AUTH_ONLY: Record<string, 'self' | 'by-id' | 'reference'> = {
  'GET /mushaf/editions': 'reference', // reference data, no school data
  'GET /mushaf/editions/:code/bundle': 'reference',
  'GET /me': 'self',
  'GET /me/features': 'self',
  'PUT /me/push-token': 'self',
  'GET /schools/:id': 'by-id',
  'PATCH /schools/:id': 'by-id',
  'GET /organizations/:id/summary': 'by-id',
  'GET /organizations/:id/stats': 'by-id',
};

type Route = { method: string; path: string; kind: 'public' | 'school' | 'platform' | 'authonly' | 'unprotected'; key: string };

function collectRoutes(app: INestApplication): Route[] {
  const routes: Route[] = [];
  for (const mod of app.get(ModulesContainer).values()) {
    for (const wrapper of mod.controllers.values()) {
      const cls = wrapper.metatype as (new (...a: never[]) => object) | null;
      if (!cls) continue;
      const base = Reflect.getMetadata(PATH_METADATA, cls) ?? '';
      const classGuards: unknown[] = Reflect.getMetadata(GUARDS_METADATA, cls) ?? [];
      for (const name of Object.getOwnPropertyNames(cls.prototype)) {
        const handler = (cls.prototype as Record<string, unknown>)[name];
        if (typeof handler !== 'function') continue;
        const verb = Reflect.getMetadata(METHOD_METADATA, handler);
        if (verb === undefined) continue;
        const sub = Reflect.getMetadata(PATH_METADATA, handler);
        const guards = [...classGuards, ...(Reflect.getMetadata(GUARDS_METADATA, handler) ?? [])];
        const isPublic = Reflect.getMetadata(IS_PUBLIC, handler) ?? Reflect.getMetadata(IS_PUBLIC, cls);
        const path = '/' + [base, sub === '/' ? '' : sub].map((p: string) => String(p).replace(/^\/+|\/+$/g, '')).filter(Boolean).join('/');
        const method = RequestMethod[verb];
        const kind: Route['kind'] = isPublic ? 'public'
          : guards.includes(SchoolScopeGuard) ? 'school'
          : guards.includes(PlatformAdminGuard) ? 'platform'
          : `${method} ${path}` in AUTH_ONLY ? 'authonly'
          : 'unprotected';
        routes.push({ method, path, kind, key: `${method} ${path}` });
      }
    }
  }
  return routes;
}

const admin = adminPool();
let app: INestApplication;
let routes: Route[] = [];
const users: string[] = [];
const schools: string[] = [];
let tokenA = '';
let schoolA = '';
let schoolB = '';

const http = () => request(app.getHttpServer());
const concretePath = (p: string) => p.replace(/:[A-Za-z_]+/g, () => randomUUID());
const send = (r: Route, headers: Record<string, string> = {}) => {
  const verb = r.method.toLowerCase() as 'get' | 'post' | 'put' | 'patch' | 'delete';
  return http()[verb](concretePath(r.path)).set(headers);
};

describe('every endpoint enforces tenant isolation (T018)', () => {
  beforeAll(async () => {
    app = await createApp();
    routes = collectRoutes(app);
    const A = await seedSchool(admin, 'A');
    const B = await seedSchool(admin, 'B');
    schoolA = A.id; schoolB = B.id;
    schools.push(A.id, B.id);
    const u = await seedUser(admin);
    users.push(u.id);
    await seedMembership(admin, u.id, A.id, 'school_admin');
    tokenA = (await http().post('/auth/login').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token;
  });

  afterAll(async () => {
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
  });

  it('finds the routes (guards against a broken enumeration)', () => {
    expect(routes.length).toBeGreaterThan(35);
    expect(routes.some((r) => r.key === 'POST /auth/login')).toBe(true);
  });

  it('no route is left without a tenant guard', () => {
    expect(routes.filter((r) => r.kind === 'unprotected').map((r) => r.key)).toEqual([]);
  });

  it('public routes are exactly the reviewed allowlist', () => {
    const open = routes.filter((r) => r.kind === 'public').map((r) => r.key);
    expect(open.filter((k) => !PUBLIC_ALLOWLIST.has(k))).toEqual([]);
    expect([...PUBLIC_ALLOWLIST].filter((k) => !open.includes(k))).toEqual([]);
  });

  it('school routes: no token is 401, and another school is 404 (never 403)', async () => {
    const school = routes.filter((r) => r.kind === 'school');
    expect(school.length).toBeGreaterThanOrEqual(20);
    const bad: string[] = [];
    for (const r of school) {
      const anon = await send(r, { 'X-School-Id': schoolA });
      if (anon.status !== 401) bad.push(`${r.key} without token -> ${anon.status}`);
      const other = await send(r, { Authorization: `Bearer ${tokenA}`, 'X-School-Id': schoolB });
      if (other.status !== 404) bad.push(`${r.key} as member of A against school B -> ${other.status}`);
      const nonexistent = await send(r, { Authorization: `Bearer ${tokenA}`, 'X-School-Id': randomUUID() });
      if (nonexistent.status !== 404) bad.push(`${r.key} against a school that does not exist -> ${nonexistent.status}`);
    }
    expect(bad).toEqual([]);
  }, 120_000);

  it('the auth-only list is exact and by-id routes hide other schools and organizations (404)', async () => {
    const found = routes.filter((r) => r.kind === 'authonly').map((r) => r.key).sort();
    expect(found).toEqual(Object.keys(AUTH_ONLY).sort());
    const bad: string[] = [];
    for (const r of routes.filter((x) => x.kind === 'authonly' && AUTH_ONLY[x.key] === 'by-id')) {
      const verb = r.method.toLowerCase() as 'get' | 'patch';
      const foreign = await http()[verb](r.path.replace(':id', schoolB)).set({ Authorization: `Bearer ${tokenA}` }).send({ name: 'x1' });
      if (foreign.status !== 404) bad.push(`${r.key} with another school's id -> ${foreign.status}`);
      const unknown = await http()[verb](r.path.replace(':id', randomUUID())).set({ Authorization: `Bearer ${tokenA}` }).send({ name: 'x1' });
      if (unknown.status !== 404) bad.push(`${r.key} with an unknown id -> ${unknown.status}`);
      const anon = await http()[verb](r.path.replace(':id', schoolA));
      if (anon.status !== 401) bad.push(`${r.key} without token -> ${anon.status}`);
    }
    expect(bad).toEqual([]);
  });

  it('reference routes need a token', async () => {
    for (const r of routes.filter((x) => x.kind === 'authonly' && AUTH_ONLY[x.key] === 'reference')) {
      expect((await send(r)).status, r.key).toBe(401);
    }
  });

  it('platform routes: a school member is 403, no token is 401', async () => {
    const platform = routes.filter((r) => r.kind === 'platform');
    expect(platform.length).toBeGreaterThanOrEqual(3);
    const bad: string[] = [];
    for (const r of platform) {
      const anon = await send(r);
      if (anon.status !== 401) bad.push(`${r.key} without token -> ${anon.status}`);
      const member = await send(r, { Authorization: `Bearer ${tokenA}` });
      if (member.status !== 403) bad.push(`${r.key} as school admin -> ${member.status}`);
    }
    expect(bad).toEqual([]);
  }, 120_000);
});
