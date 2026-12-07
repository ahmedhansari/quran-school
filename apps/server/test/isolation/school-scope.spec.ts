import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { randomUUID } from 'node:crypto';
import { Controller, Get, Module, UseGuards, type INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { PrismaModule } from '../../src/common/prisma/prisma.module.js';
import { PrismaService } from '../../src/common/prisma/prisma.service.js';
import { SchoolScopeGuard } from '../../src/common/school-scope/school-scope.guard.js';
import { SchoolId } from '../../src/common/school-scope/school-id.decorator.js';
import { adminPool } from '../helpers/db.js';

@Controller('students')
@UseGuards(SchoolScopeGuard)
class StudentsProbe {
  constructor(private readonly prisma: PrismaService) {}
  @Get()
  list(@SchoolId() schoolId: string) {
    return this.prisma.withSchool(schoolId, (tx) =>
      tx.student.findMany({ select: { full_name: true } }),
    );
  }
}

@Module({ imports: [PrismaModule], controllers: [StudentsProbe] })
class ProbeModule {}

const admin = adminPool();
const schoolA = randomUUID();
const schoolB = randomUUID();
const outsider = randomUUID();
let app: INestApplication;

// Stand-in for the real auth (T031): the test sets the caller's memberships in a header.
const fakeAuth = (req: any, _res: any, next: () => void) => {
  const raw = req.header('x-test-user');
  req.user = raw ? JSON.parse(raw) : undefined;
  next();
};
const asMemberOf = (...schools: string[]) =>
  JSON.stringify({ id: randomUUID(), isPlatformAdmin: false, memberships: schools.map((s) => ({ school_id: s, role: 'teacher' })) });

describe('SchoolScopeGuard + PrismaService.withSchool (T013)', () => {
  beforeAll(async () => {
    const editionId = randomUUID();
    await admin.query(`INSERT INTO mushaf_editions (id, code, riwayah, name) VALUES ($1, $2, 'qalun', 't')`, [editionId, `t-${editionId}`]);
    for (const [id, n] of [[schoolA, 'A'], [schoolB, 'B']]) {
      await admin.query(`INSERT INTO schools (id, name, mushaf_edition_id) VALUES ($1, $2, $3)`, [id, `s-${n}`, editionId]);
      await admin.query(
        `INSERT INTO students (id, global_student_id, school_id, full_name, gender) VALUES ($1, $2, $3, $4, 'm')`,
        [randomUUID(), randomUUID(), id, `student-${n}`],
      );
    }
    const mod = await Test.createTestingModule({ imports: [ProbeModule] }).compile();
    app = mod.createNestApplication();
    app.use(fakeAuth);
    await app.init();
  });

  afterAll(async () => {
    await app.close();
    await admin.query(`DELETE FROM students WHERE school_id = ANY($1)`, [[schoolA, schoolB]]);
    await admin.query(`DELETE FROM schools WHERE id = ANY($1)`, [[schoolA, schoolB]]);
    await admin.end();
  });

  const get = (school: string | undefined, user?: string) => {
    const r = request(app.getHttpServer()).get('/students');
    if (school) r.set('X-School-Id', school);
    if (user) r.set('X-Test-User', user);
    return r;
  };

  it('member of A reading A gets only A rows', async () => {
    const res = await get(schoolA, asMemberOf(schoolA)).expect(200);
    expect(res.body).toEqual([{ full_name: 'student-A' }]);
  });

  it('member of A asking for B gets 404 (does not reveal that B exists)', async () => {
    await get(schoolB, asMemberOf(schoolA)).expect(404);
  });

  it('a school that does not exist gets the same 404', async () => {
    await get(outsider, asMemberOf(schoolA)).expect(404);
  });

  it('missing or malformed X-School-Id is a 400', async () => {
    await get(undefined, asMemberOf(schoolA)).expect(400);
    await get('not-a-uuid', asMemberOf(schoolA)).expect(400);
  });

  it('unauthenticated caller gets 401', async () => {
    await get(schoolA).expect(401);
  });

  it('platform admin may enter any school', async () => {
    const admin_ = JSON.stringify({ id: randomUUID(), isPlatformAdmin: true, memberships: [] });
    const res = await get(schoolB, admin_).expect(200);
    expect(res.body).toEqual([{ full_name: 'student-B' }]);
  });

  it('the school context never leaks between consecutive requests on pooled connections', async () => {
    for (let i = 0; i < 6; i++) {
      const s = i % 2 ? schoolB : schoolA;
      const res = await get(s, asMemberOf(schoolA, schoolB)).expect(200);
      expect(res.body).toEqual([{ full_name: `student-${i % 2 ? 'B' : 'A'}` }]);
    }
  });
});
