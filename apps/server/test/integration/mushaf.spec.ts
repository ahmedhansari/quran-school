import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedUser } from '../helpers/app.js';
import { seedMushaf } from '../../src/modules/mushaf/seed.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
let token = '';
const http = () => request(app.getHttpServer());

describe('mushaf reference data (T052)', () => {
  beforeAll(async () => {
    await seedMushaf(admin);
    app = await createApp();
    const u = await seedUser(admin);
    users.push(u.id);
    token = (await http().post('/auth/login').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token;
  });
  afterAll(async () => {
    await cleanup(admin, { users });
    await app.close();
    await admin.end();
  });

  it('seeding twice changes nothing (idempotent)', async () => {
    await seedMushaf(admin);
    const n = await admin.query(`SELECT count(*)::int AS n FROM ayah_pages p JOIN mushaf_editions e ON e.id = p.edition_id WHERE e.code = 'qalun-libya'`);
    expect(n.rows[0].n).toBe(6214);
    const e = await admin.query(`SELECT count(*)::int AS n FROM mushaf_editions WHERE code = 'qalun-libya'`);
    expect(e.rows[0].n).toBe(1);
  });

  it('stores one row per ayah with start page, end page and juz', async () => {
    const { rows } = await admin.query(
      `SELECT p.page, p.last_page, p.juz FROM ayah_pages p JOIN mushaf_editions e ON e.id = p.edition_id
        WHERE e.code = 'qalun-libya' AND p.surah = 2 AND p.ayah = 218`,
    );
    expect(rows).toEqual([{ page: 34, last_page: 35, juz: 2 }]);
  });

  it('stores the lines of every ayah, the non-text lines and the 480 thumns', async () => {
    const q = async (t: string) => (await admin.query(`SELECT count(*)::int AS n FROM ${t} x JOIN mushaf_editions e ON e.id = x.edition_id WHERE e.code = 'qalun-libya'`)).rows[0].n;
    expect(await q('ayah_lines')).toBe(6214);
    expect(await q('page_lines')).toBe(337);
    expect(await q('edition_divisions')).toBe(480);
    const { rows } = await admin.query(
      `SELECT d.surah, d.ayah, d.page, d.line FROM edition_divisions d JOIN mushaf_editions e ON e.id = d.edition_id WHERE e.code = 'qalun-libya' AND d.thumn = 241`,
    );
    expect(rows).toEqual([{ surah: 18, ayah: 75, page: 302, line: 1 }]);
    const l = await admin.query(
      `SELECT start_page, start_line, end_page, end_line FROM ayah_lines x JOIN mushaf_editions e ON e.id = x.edition_id WHERE e.code = 'qalun-libya' AND surah = 2 AND ayah = 218`,
    );
    expect(l.rows).toEqual([{ start_page: 34, start_line: 14, end_page: 35, end_line: 3 }]);
  });

  it('rejects a thumn outside 1..480 and a second ayah row', async () => {
    await expect(admin.query(`UPDATE edition_divisions SET thumn = 481 WHERE thumn = 480`)).rejects.toThrow(/check|violates/i);
    await expect(
      admin.query(`INSERT INTO ayah_lines SELECT * FROM ayah_lines WHERE surah = 1 AND ayah = 1`),
    ).rejects.toThrow(/duplicate key/);
  });

  it('lists the editions that have data', async () => {
    const res = await http().get('/mushaf/editions').set({ Authorization: `Bearer ${token}` }).expect(200);
    const q = res.body.find((e: { code: string }) => e.code === 'qalun-libya');
    expect(q).toMatchObject({ code: 'qalun-libya', riwayah: 'qalun', pages: 602 });
  });

  it('serves a compact bundle with surahs, page ranges and juz starts', async () => {
    const res = await http().get('/mushaf/editions/qalun-libya/bundle').set({ Authorization: `Bearer ${token}` }).expect(200);
    const b = res.body;
    expect(b.edition).toMatchObject({ code: 'qalun-libya', riwayah: 'qalun' });
    expect(b.surahs).toHaveLength(114);
    expect(b.surahs[0]).toEqual({ number: 1, name_ar: 'الفاتحة', ayah_count: 7 });
    expect(b.pages).toHaveLength(602);
    expect(b.pages[33]).toEqual({ page: 34, first: [2, 214], last: [2, 218] });
    expect(b.pages[34]).toEqual({ page: 35, first: [2, 218], last: [2, 222] });
    expect(b.juz_starts).toHaveLength(30);
    expect(b.juz_starts[21]).toEqual({ juz: 22, surah: 33, ayah: 35 });
    expect(JSON.stringify(b).length).toBeLessThan(120_000);
  });

  it('puts the line of every ayah, the non-text lines and the 480 thumns in the bundle', async () => {
    const b = (await http().get('/mushaf/editions/qalun-libya/bundle').set({ Authorization: `Bearer ${token}` }).expect(200)).body;
    // ayah_lines: flat [start_line, end_line] pairs, one per ayah in surah/ayah order (pages come from `pages`)
    expect(b.ayah_lines).toHaveLength(6214 * 2);
    expect(b.ayah_lines.slice(0, 4)).toEqual([2, 2, 2, 2]); // 1:1 on line 2; 1:2 on line 2
    const at = (s: number, a: number) => {
      const before = b.surahs.filter((x: { number: number }) => x.number < s).reduce((n: number, x: { ayah_count: number }) => n + x.ayah_count, 0);
      const i = (before + a - 1) * 2;
      return [b.ayah_lines[i], b.ayah_lines[i + 1]];
    };
    expect(at(2, 218)).toEqual([14, 3]); // starts on page 34 line 14, ends on page 35 line 3
    expect(b.page_lines).toHaveLength(337);
    expect(b.page_lines[0]).toEqual([1, 1, 'basmalah']);
    expect(b.divisions).toHaveLength(480);
    expect(b.divisions[0]).toEqual([1, 1, 1, 2]);
    expect(b.divisions[240]).toEqual([18, 75, 302, 1]); // thumn 241 = start of juz 16
  });

  it('keeps the bundle small on the wire', async () => {
    const res = await http().get('/mushaf/editions/qalun-libya/bundle').set({ Authorization: `Bearer ${token}`, 'Accept-Encoding': 'gzip' }).expect(200);
    const { gzipSync } = await import('node:zlib');
    expect(gzipSync(JSON.stringify(res.body)).length).toBeLessThan(40_000);
  });

  it('supports ETag: an unchanged bundle answers 304', async () => {
    const first = await http().get('/mushaf/editions/qalun-libya/bundle').set({ Authorization: `Bearer ${token}` }).expect(200);
    const etag = first.headers.etag as string;
    expect(etag).toBeTruthy();
    await http().get('/mushaf/editions/qalun-libya/bundle').set({ Authorization: `Bearer ${token}`, 'If-None-Match': etag }).expect(304);
  });

  it('needs a token, and an unknown edition is 404', async () => {
    await http().get('/mushaf/editions').expect(401);
    await http().get('/mushaf/editions/qalun-libya/bundle').expect(401);
    await http().get('/mushaf/editions/nope/bundle').set({ Authorization: `Bearer ${token}` }).expect(404);
  });

  it('reference data cannot be changed by the application user', async () => {
    const { Pool } = await import('pg');
    const app_ = new Pool({ connectionString: process.env.DATABASE_URL ?? 'postgresql://app_user:app_user@localhost:5432/quran_school' });
    await expect(app_.query(`UPDATE ayah_pages SET page = 1`)).rejects.toThrow(/permission denied/);
    await expect(app_.query(`DELETE FROM edition_surahs`)).rejects.toThrow(/permission denied/);
    for (const t of ['ayah_lines', 'page_lines', 'edition_divisions']) {
      await expect(app_.query(`DELETE FROM ${t}`)).rejects.toThrow(/permission denied/);
      expect((await app_.query(`SELECT count(*)::int AS n FROM ${t}`)).rows[0].n).toBeGreaterThan(0);
    }
    await app_.end();
  });
});
