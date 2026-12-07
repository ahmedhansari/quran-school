import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import ExcelJS from 'exceljs';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedStudent, seedUser } from '../helpers/app.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A: { id: string };
let B: { id: string };
let adminA: string;
let adminB: string;
let teacherA: string;
let halaqaNoor: string;
let halaqaFurqan: string;

const STUDENT_HEADERS = ['اسم الطالب', 'الجنس', 'تاريخ الميلاد', 'الحلقة', 'اسم ولي الأمر', 'هاتف ولي الأمر', 'صلة القرابة'];
const TEACHER_HEADERS = ['اسم المعلم', 'هاتف المعلم', 'الحلقة'];
type Cell = string | Date | null;

const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school });
const tokenFor = async (phone: string) => (await http().post('/auth/login').send({ phone, password: PASSWORD }).expect(201)).body.access_token as string;
async function workbook(students: Cell[][], teachers: Cell[][] = []) {
  const wb = new ExcelJS.Workbook();
  wb.addWorksheet('الطلاب').addRows([STUDENT_HEADERS, ...students]);
  wb.addWorksheet('المعلمون').addRows([TEACHER_HEADERS, ...teachers]);
  return Buffer.from(await wb.xlsx.writeBuffer());
}
async function preview(buf: Buffer, token = adminA, school = A.id) {
  const up = await http().post('/imports').set(as(token, school)).attach('file', buf, 'f.xlsx').expect(201);
  for (let i = 0; i < 300; i++) {
    const r = await http().get(`/imports/${up.body.id}`).set(as(token, school)).expect(200);
    if (r.body.status !== 'parsing') return r.body as { id: string; status: string; valid_count: number };
    await new Promise((res) => setTimeout(res, 100));
  }
  throw new Error('parse timeout');
}
const commit = (id: string, token = adminA, school = A.id) => http().post(`/imports/${id}/commit`).set(as(token, school));
const count = async (table: string, school = A.id) =>
  (await admin.query(`SELECT count(*)::int AS n FROM ${table} WHERE school_id = $1`, [school])).rows[0].n as number;
const phoneOf = (prefix: number, i: number) => `09${String(prefix * 1_000_000 + i).padStart(8, '0')}`;
async function trackPhones(phones: string[]) {
  const { rows } = await admin.query(`SELECT id FROM users WHERE phone = ANY($1)`, [phones.map((p) => `+218${p.slice(1)}`)]);
  users.push(...rows.map((r: { id: string }) => r.id));
}

describe('Excel import: saving (T060, T062)', () => {
  beforeAll(async () => {
    app = await createApp();
    A = await seedSchool(admin, 'A');
    B = await seedSchool(admin, 'B');
    schools.push(A.id, B.id);
    const a = await seedUser(admin);
    const b = await seedUser(admin);
    const t = await seedUser(admin);
    users.push(a.id, b.id, t.id);
    await seedMembership(admin, a.id, A.id, 'school_admin');
    await seedMembership(admin, b.id, B.id, 'school_admin');
    await seedMembership(admin, t.id, A.id, 'teacher');
    adminA = await tokenFor(a.phone);
    adminB = await tokenFor(b.phone);
    teacherA = await tokenFor(t.phone);
    const h = await admin.query(`INSERT INTO halaqat (school_id, name) VALUES ($1,'حلقة النور'), ($1,'حلقة الفرقان') RETURNING id, name`, [A.id]);
    halaqaNoor = h.rows.find((r: { name: string }) => r.name === 'حلقة النور').id;
    halaqaFurqan = h.rows.find((r: { name: string }) => r.name === 'حلقة الفرقان').id;
  });
  afterAll(async () => {
    await app.close();
    await cleanup(admin, { users, schools });
    await admin.end();
  });

  it('300 rows with 5 mistakes: 295 are saved, in one go, and each new guardian gets a working code', async () => {
    const bad = new Set([12, 57, 101, 150, 299]);
    const rows: Cell[][] = [];
    for (let r = 2; r <= 301; r++) {
      rows.push(bad.has(r) ? ['', 'ذكر', null, null, null, null, null] : [`طالب ${r}`, r % 2 ? 'ذكر' : 'أنثى', null, null, `ولي ${r}`, phoneOf(1, r), 'أب']);
    }
    const p = await preview(await workbook(rows));
    expect(p.valid_count).toBe(295);
    const before = await count('students');
    const res = await commit(p.id).expect(201);
    expect(res.body).toMatchObject({ saved_students: 295, saved_teachers: 0, skipped_existing: 0 });
    expect(res.body.setup_codes).toHaveLength(295);
    expect((await count('students')) - before).toBe(295);
    expect((await admin.query(`SELECT count(*)::int AS n FROM guardian_links WHERE school_id = $1`, [A.id])).rows[0].n).toBe(295);
    const g = await http().get(`/imports/${p.id}`).set(as(adminA, A.id)).expect(200);
    expect(g.body.status).toBe('done');
    await trackPhones(rows.map((r) => r[5] as string).filter(Boolean));

    const one = res.body.setup_codes[0] as { code: string; phone: string; students: string[] };
    expect(one.code).toMatch(/^[A-Z0-9]{4}-[A-Z0-9]{4}$/);
    expect(one.students).toHaveLength(1);
    const s = await http().post('/auth/setup-code/redeem').send({ code: one.code, phone: one.phone, password: 'guardian-pass-1' }).expect(201);
    expect(s.body.memberships).toEqual([expect.objectContaining({ school_id: A.id, role: 'guardian' })]);
  });

  it('a guardian who already has an account is linked, never duplicated, and keeps their password', async () => {
    const existing = await seedUser(admin);
    users.push(existing.id);
    const local = `0${existing.phone.slice(4)}`;
    const p = await preview(await workbook([['طالب بولي قديم', 'ذكر', null, null, 'ولي قديم', local, 'أب']]));
    const res = await commit(p.id).expect(201);
    expect(res.body.saved_students).toBe(1);
    expect(res.body.setup_codes).toEqual([]); // no code, no reset
    const { rows } = await admin.query(`SELECT count(*)::int AS n FROM users WHERE phone = $1`, [existing.phone]);
    expect(rows[0].n).toBe(1);
    const link = await admin.query(`SELECT 1 FROM guardian_links WHERE guardian_user_id = $1 AND school_id = $2`, [existing.id, A.id]);
    expect(link.rowCount).toBe(1);
    const m = await admin.query(`SELECT role FROM memberships WHERE user_id = $1 AND school_id = $2`, [existing.id, A.id]);
    expect(m.rows.map((x) => x.role)).toEqual(['guardian']);
    await tokenFor(existing.phone); // password unchanged
  });

  it('siblings share one guardian account and one code', async () => {
    const ph = phoneOf(2, 1);
    const p = await preview(await workbook([
      ['أخ أول', 'ذكر', null, null, 'ولي مشترك', ph, 'أب'],
      ['أخ ثان', 'ذكر', null, null, 'ولي مشترك', ph, 'أب'],
    ]));
    const res = await commit(p.id).expect(201);
    expect(res.body.saved_students).toBe(2);
    expect(res.body.setup_codes).toHaveLength(1);
    expect(res.body.setup_codes[0].students.sort()).toEqual(['أخ أول', 'أخ ثان']);
    await trackPhones([ph]);
    const { rows } = await admin.query(`SELECT count(*)::int AS n FROM guardian_links WHERE guardian_user_id = (SELECT id FROM users WHERE phone = $1)`, [`+218${ph.slice(1)}`]);
    expect(rows[0].n).toBe(2);
  });

  it('teachers and halaqa enrolments are saved; the first teacher of a halaqa becomes its primary', async () => {
    const tph = phoneOf(3, 1);
    const tph2 = phoneOf(3, 2);
    const p = await preview(await workbook(
      [['طالب في الحلقة', 'ذكر', null, 'حلقة النور', null, null, null]],
      [['معلم أول', tph, 'حلقة النور'], ['معلم ثان', tph2, 'حلقة النور']],
    ));
    const res = await commit(p.id).expect(201);
    expect(res.body).toMatchObject({ saved_students: 1, saved_teachers: 2 });
    expect(res.body.teacher_codes).toHaveLength(2);
    await trackPhones([tph, tph2]);
    const enr = await admin.query(`SELECT 1 FROM enrollments WHERE school_id = $1 AND halaqa_id = $2 AND to_date IS NULL`, [A.id, halaqaNoor]);
    expect(enr.rowCount).toBe(1);
    const ht = await admin.query(
      `SELECT u.phone, ht.is_primary FROM halaqa_teachers ht JOIN memberships m ON m.id = ht.membership_id JOIN users u ON u.id = m.user_id WHERE ht.halaqa_id = $1 ORDER BY ht.is_primary DESC`, [halaqaNoor]);
    expect(ht.rows).toHaveLength(2);
    expect(ht.rows.filter((r) => r.is_primary)).toHaveLength(1);
    expect(ht.rows[0].phone).toBe(`+218${tph.slice(1)}`);
    const code = res.body.teacher_codes[0] as { phone: string; code: string };
    await http().post('/auth/setup-code/redeem').send({ code: code.code, phone: code.phone, password: 'teacher-pass-1' }).expect(201);
  });

  it('is all-or-nothing: if a halaqa filled up since the preview, nothing at all is saved', async () => {
    const ph = phoneOf(4, 1);
    const p = await preview(await workbook([
      ['طالب أول ناجح', 'ذكر', null, null, 'ولي ناجح', ph, 'أب'],
      ['طالب الحلقة الممتلئة', 'ذكر', null, 'حلقة الفرقان', null, null, null],
    ]));
    // between preview and save, the halaqa is filled to its 20 seats
    for (let i = 0; i < 20; i++) {
      const sid = await seedStudent(admin, A.id, `شاغل ${i}`);
      await admin.query(`INSERT INTO enrollments (school_id, student_id, halaqa_id, from_date) VALUES ($1,$2,$3,current_date)`, [A.id, sid, halaqaFurqan]);
    }
    const students = await count('students');
    const usersBefore = (await admin.query(`SELECT count(*)::int AS n FROM users WHERE phone = $1`, [`+218${ph.slice(1)}`])).rows[0].n;
    const r = await commit(p.id).expect(409);
    expect(r.body.error.code).toBe('HALAQA_FULL');
    expect(await count('students')).toBe(students);
    expect((await admin.query(`SELECT count(*)::int AS n FROM users WHERE phone = $1`, [`+218${ph.slice(1)}`])).rows[0].n).toBe(usersBefore);
    const g = await http().get(`/imports/${p.id}`).set(as(adminA, A.id)).expect(200);
    expect(g.body.status).toBe('preview'); // can be retried after fixing the halaqa
  });

  it('a student already imported (same name, same guardian) is skipped, not duplicated', async () => {
    const ph = phoneOf(5, 1);
    const file = await workbook([['طالب مكرر الحفظ', 'ذكر', null, null, 'ولي مكرر', ph, 'أب']]);
    const first = await commit((await preview(file)).id).expect(201);
    expect(first.body.saved_students).toBe(1);
    await trackPhones([ph]);
    const second = await commit((await preview(file)).id).expect(201);
    expect(second.body).toMatchObject({ saved_students: 0, skipped_existing: 1 });
    expect(second.body.setup_codes).toEqual([]);
  });

  it('only a preview can be saved, only once, only by the school admin, only in its own school', async () => {
    const p = await preview(await workbook([['طالب مرة واحدة', 'ذكر', null, null, null, null, null]]));
    await commit(p.id, teacherA).expect(403);
    await commit(p.id, adminB, B.id).expect(404);
    await commit(p.id).expect(201);
    const again = await commit(p.id).expect(409);
    expect(again.body.error.code).toBe('IMPORT_NOT_READY');
    const bad = await preview(Buffer.from('not a workbook'));
    expect(bad.status).toBe('failed');
    await commit(bad.id).expect(409);
    await http().post('/imports/00000000-0000-4000-8000-000000000000/commit').set(as(adminA, A.id)).expect(404);
    const { rows } = await admin.query(`SELECT count(*)::int AS n FROM audit_log WHERE school_id = $1 AND action = 'import.commit'`, [A.id]);
    expect(rows[0].n).toBeGreaterThanOrEqual(1);
  });

  it('saves 1,000 rows (upload, preview and save) in well under 30 seconds', async () => {
    const rows: Cell[][] = Array.from({ length: 1000 }, (_, i) => [`طالب كبير ${i}`, 'ذكر', null, null, `ولي كبير ${i}`, phoneOf(6, i), 'أب']);
    const t0 = Date.now();
    const p = await preview(await workbook(rows));
    const res = await commit(p.id).expect(201);
    expect(res.body.saved_students).toBe(1000);
    expect(Date.now() - t0).toBeLessThan(30_000);
    await trackPhones(rows.map((r) => r[5] as string));
  });
});
