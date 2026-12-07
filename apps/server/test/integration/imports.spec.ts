import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import ExcelJS from 'exceljs';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A: { id: string };
let B: { id: string };
let adminA: string;
let adminB: string;
let teacherA: string;

const STUDENT_HEADERS = ['اسم الطالب', 'الجنس', 'تاريخ الميلاد', 'الحلقة', 'اسم ولي الأمر', 'هاتف ولي الأمر', 'صلة القرابة'];
const TEACHER_HEADERS = ['اسم المعلم', 'هاتف المعلم', 'الحلقة'];

const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school });
const tokenFor = async (phone: string) => (await http().post('/auth/login').send({ phone, password: PASSWORD }).expect(201)).body.access_token as string;

type Cell = string | Date | number | null;
async function workbook(students: Cell[][], teachers: Cell[][] = []) {
  const wb = new ExcelJS.Workbook();
  wb.addWorksheet('الطلاب').addRows([STUDENT_HEADERS, ...students]);
  wb.addWorksheet('المعلمون').addRows([TEACHER_HEADERS, ...teachers]);
  return Buffer.from(await wb.xlsx.writeBuffer());
}
const upload = (buf: Buffer, token = adminA, school = A.id, name = 'file.xlsx') =>
  http().post('/imports').set(as(token, school)).attach('file', buf, name);
async function waitPreview(id: string, token = adminA, school = A.id) {
  for (let i = 0; i < 300; i++) {
    const r = await http().get(`/imports/${id}`).set(as(token, school)).expect(200);
    if (r.body.status !== 'parsing') return r.body;
    await new Promise((res) => setTimeout(res, 100));
  }
  throw new Error('import did not finish parsing');
}
const phone = (i: number) => `09${String(10000000 + i)}`.slice(0, 11);

describe('Excel import: template, upload and preview (T060, T061, T062)', () => {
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
    await admin.query(`INSERT INTO halaqat (school_id, name) VALUES ($1,'حلقة النور'), ($1,'حلقة الفرقان')`, [A.id]);
  });
  afterAll(async () => {
    await app.close();
    await cleanup(admin, { users, schools });
    await admin.end();
  });

  it('the template has Arabic columns, an example row, dropdowns and this school’s halaqat', async () => {
    await http().get('/imports/template').set(as(teacherA, A.id)).expect(403);
    const res = await http().get('/imports/template').set(as(adminA, A.id)).buffer(true).parse((r, cb) => {
      const chunks: Buffer[] = [];
      r.on('data', (c: Buffer) => chunks.push(c));
      r.on('end', () => cb(null, Buffer.concat(chunks)));
    }).expect(200);
    expect(res.headers['content-type']).toContain('spreadsheetml');
    const wb = new ExcelJS.Workbook();
    await wb.xlsx.load(res.body as Buffer);
    expect(wb.worksheets.map((w) => w.name)).toEqual(expect.arrayContaining(['الطلاب', 'المعلمون', 'تعليمات']));
    const s = wb.getWorksheet('الطلاب')!;
    expect(STUDENT_HEADERS.map((_, i) => s.getRow(1).getCell(i + 1).value)).toEqual(STUDENT_HEADERS);
    expect(JSON.stringify(s.getRow(2).getCell(1).value)).toMatch(/^"مثال:/);
    expect(s.getCell('B5').dataValidation?.type).toBe('list');
    expect(s.getCell('D5').dataValidation?.type).toBe('list');
    const t = wb.getWorksheet('المعلمون')!;
    expect(TEACHER_HEADERS.map((_, i) => t.getRow(1).getCell(i + 1).value)).toEqual(TEACHER_HEADERS);
    const all: string[] = [];
    wb.eachSheet((w) => w.eachRow((r) => r.eachCell((c) => all.push(JSON.stringify(c.value).replace(/^"|"$/g, '')))));
    expect(all).toContain('حلقة النور');
    expect(all).toContain('حلقة الفرقان');
    // the other school's template never lists A's halaqat
    const other = await http().get('/imports/template').set(as(adminB, B.id)).buffer(true).parse((r, cb) => {
      const chunks: Buffer[] = [];
      r.on('data', (c: Buffer) => chunks.push(c));
      r.on('end', () => cb(null, Buffer.concat(chunks)));
    }).expect(200);
    const wb2 = new ExcelJS.Workbook();
    await wb2.xlsx.load(other.body as Buffer);
    const all2: string[] = [];
    wb2.eachSheet((w) => w.eachRow((r) => r.eachCell((c) => all2.push(JSON.stringify(c.value).replace(/^"|"$/g, '')))));
    expect(all2).not.toContain('حلقة النور');
  });

  it('300 rows with 5 mistakes: the 5 errors show with their row numbers and nothing is saved yet', async () => {
    const bad: Record<number, Cell[]> = {
      12: ['', 'ذكر', null, null, null, null, null], // missing name
      57: ['طالب خطأ جنس', 'xyz', null, null, null, null, null],
      101: ['طالب خطأ هاتف', 'ذكر', null, null, 'ولي أمر', '12345', 'أب'],
      150: ['طالب خطأ حلقة', 'أنثى', null, 'حلقة غير موجودة', null, null, null],
      299: ['طالب خطأ تاريخ', 'ذكر', 'not a date', null, null, null, null],
    };
    const rows: Cell[][] = [];
    for (let r = 2; r <= 301; r++) {
      rows.push(bad[r] ?? [`طالب ${r}`, r % 2 ? 'ذكر' : 'أنثى', new Date(Date.UTC(2014, 2, 15)), null, `ولي ${r}`, phone(r), 'أب']);
    }
    const before = await admin.query(`SELECT count(*)::int AS n FROM students WHERE school_id = $1`, [A.id]);
    const up = await upload(await workbook(rows)).expect(201);
    expect(up.body.status).toBe('parsing');
    const p = await waitPreview(up.body.id);
    expect(p.status).toBe('preview');
    expect(p.valid_count).toBe(295);
    expect(p.error_count).toBe(5);
    expect(p.errors.map((e: { row: number }) => e.row).sort((x: number, y: number) => x - y)).toEqual([12, 57, 101, 150, 299]);
    const byRow = Object.fromEntries(p.errors.map((e: { row: number }) => [e.row, e]));
    expect(byRow[12]).toMatchObject({ sheet: 'الطلاب', code: 'MISSING_NAME' });
    expect(byRow[57].code).toBe('INVALID_GENDER');
    expect(byRow[101].code).toBe('INVALID_PHONE');
    expect(byRow[150].code).toBe('UNKNOWN_HALAQA');
    expect(byRow[299].code).toBe('INVALID_DATE');
    expect(typeof byRow[12].message).toBe('string');
    const after = await admin.query(`SELECT count(*)::int AS n FROM students WHERE school_id = $1`, [A.id]);
    expect(after.rows[0].n).toBe(before.rows[0].n);
  });

  it('accepts the common ways people type phones, dates, genders and relations', async () => {
    const rows: Cell[][] = [
      ['طالب أول', 'ذكر', new Date(Date.UTC(2013, 0, 5)), 'حلقة النور', 'والد', '0912345678', 'أب'],
      ['طالب ثان', 'أنثى', '15/03/2014', null, 'والدة', '+218912345679', 'أم'],
      ['طالب ثالث', 'm', '٢٠١٥-٠٦-٠١', null, 'قريب', '٠٩١٢٣٤٥٦٧٨', 'آخر'], // Arabic digits, same guardian as row 2? no: same as row 1
      ['طالب رابع', 'f', '01-02-2012', 'حلقة الفرقان', null, null, null],
    ];
    const p = await waitPreview((await upload(await workbook(rows)).expect(201)).body.id);
    expect(p.errors).toEqual([]);
    expect(p.valid_count).toBe(4);
    expect(p.guardian_count).toBe(2); // rows 1 and 3 share a guardian phone (siblings)
  });

  it('flags a repeated student and a halaqa over its 20-student cap', async () => {
    const dup: Cell[][] = [
      ['طالب مكرر', 'ذكر', null, null, 'ولي مكرر', '0911111111', 'أب'],
      ['طالب مكرر', 'ذكر', null, null, 'ولي مكرر', '0911111111', 'أب'],
    ];
    const pd = await waitPreview((await upload(await workbook(dup)).expect(201)).body.id);
    expect(pd.errors).toHaveLength(1);
    expect(pd.errors[0]).toMatchObject({ row: 3, code: 'DUPLICATE_IN_FILE' });

    const many: Cell[][] = Array.from({ length: 22 }, (_, i) => [`طالب حلقة ${i}`, 'ذكر', null, 'حلقة الفرقان', null, null, null]);
    const pm = await waitPreview((await upload(await workbook(many)).expect(201)).body.id);
    expect(pm.valid_count).toBe(20);
    expect(pm.errors.map((e: { code: string }) => e.code)).toEqual(['HALAQA_FULL', 'HALAQA_FULL']);
  });

  it('reads the teachers sheet too', async () => {
    const teachers: Cell[][] = [
      ['معلم صالح', '0922222222', 'حلقة النور'],
      ['معلم هاتف خطأ', '99', null],
      ['', '0933333333', null],
    ];
    const p = await waitPreview((await upload(await workbook([], teachers)).expect(201)).body.id);
    expect(p.teacher_valid_count).toBe(1);
    expect(p.errors.map((e: { sheet: string; row: number; code: string }) => `${e.sheet}:${e.row}:${e.code}`)).toEqual([
      'المعلمون:3:INVALID_PHONE',
      'المعلمون:4:MISSING_NAME',
    ]);
  });

  it('refuses files that are not the template, with a clear reason', async () => {
    const notXlsx = await waitPreview((await upload(Buffer.from('just,some,csv'), adminA, A.id, 'x.csv').expect(201)).body.id);
    expect(notXlsx.status).toBe('failed');
    expect(notXlsx.fatal).toBe('NOT_A_WORKBOOK');
    const wb = new ExcelJS.Workbook();
    wb.addWorksheet('Sheet1').addRow(['a']);
    const wrong = await waitPreview((await upload(Buffer.from(await wb.xlsx.writeBuffer())).expect(201)).body.id);
    expect(wrong.status).toBe('failed');
    expect(wrong.fatal).toBe('MISSING_SHEET');
    await http().post('/imports').set(as(adminA, A.id)).expect(422); // no file at all
  });

  it('is limited to the school admin and to its own school; the upload is audited', async () => {
    const up = await upload(await workbook([['طالب واحد', 'ذكر', null, null, null, null, null]])).expect(201);
    await upload(await workbook([]), teacherA).expect(403);
    await http().get(`/imports/${up.body.id}`).set(as(adminB, B.id)).expect(404);
    await http().get(`/imports/${up.body.id}`).set(as(teacherA, A.id)).expect(403);
    await waitPreview(up.body.id);
    const { rows } = await admin.query(`SELECT count(*)::int AS n FROM audit_log WHERE school_id = $1 AND action = 'import.upload'`, [A.id]);
    expect(rows[0].n).toBeGreaterThanOrEqual(1);
  });

  it('parses 1,000 rows in well under 30 seconds', async () => {
    const rows: Cell[][] = Array.from({ length: 1000 }, (_, i) => [`طالب ${i}`, 'ذكر', new Date(Date.UTC(2014, 0, 1)), null, `ولي ${i}`, `09${String(20000000 + i)}`.slice(0, 11), 'أب']);
    const t0 = Date.now();
    const p = await waitPreview((await upload(await workbook(rows)).expect(201)).body.id);
    expect(p.valid_count).toBe(1000);
    expect(Date.now() - t0).toBeLessThan(30_000);
  });
});
