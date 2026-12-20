import pg from 'pg';
import { type Edition, buildAyahPages, loadEdition } from './mushaf-data.js';

export const EDITIONS = [
  { code: 'qalun-libya', riwayah: 'qalun', name: 'مصحف الأوقاف الليبي برواية قالون (الداني)' },
] as const;

/** Loads the reference data of every known edition. Idempotent: re-running replaces the same rows. Needs the owner connection (the app user cannot write these tables). */
export async function seedMushaf(pool: pg.Pool, editions: readonly (typeof EDITIONS)[number][] = EDITIONS) {
  for (const e of editions) await seedEdition(pool, e, loadEdition(e.code));
}

async function seedEdition(pool: pg.Pool, e: (typeof EDITIONS)[number], data: Edition) {
  const rows = buildAyahPages(data);
  const c = await pool.connect();
  try {
    await c.query('BEGIN');
    const up = await c.query(
      `INSERT INTO mushaf_editions (code, riwayah, name) VALUES ($1,$2,$3)
       ON CONFLICT (code) DO UPDATE SET riwayah = EXCLUDED.riwayah, name = EXCLUDED.name RETURNING id`,
      [e.code, e.riwayah, e.name],
    );
    const id: string = up.rows[0].id;
    for (const s of data.surahs) {
      await c.query(
        `INSERT INTO surahs (number, name_ar) VALUES ($1,$2) ON CONFLICT (number) DO UPDATE SET name_ar = EXCLUDED.name_ar`,
        [s.surah, data.names[s.surah - 1]],
      );
    }
    await c.query('DELETE FROM edition_surahs WHERE edition_id = $1', [id]);
    await c.query(
      `INSERT INTO edition_surahs (edition_id, surah, ayah_count) SELECT $1, s, n FROM unnest($2::int[], $3::int[]) AS t(s, n)`,
      [id, data.surahs.map((s) => s.surah), data.surahs.map((s) => s.ayah_count)],
    );
    await c.query('DELETE FROM edition_juz_starts WHERE edition_id = $1', [id]);
    await c.query(
      `INSERT INTO edition_juz_starts (edition_id, juz, surah, ayah) SELECT $1, j, s, a FROM unnest($2::int[], $3::int[], $4::int[]) AS t(j, s, a)`,
      [id, data.juz.map((j) => j.juz), data.juz.map((j) => j.surah), data.juz.map((j) => j.ayah)],
    );
    await c.query('DELETE FROM ayah_pages WHERE edition_id = $1', [id]);
    await c.query(
      `INSERT INTO ayah_pages (edition_id, surah, ayah, page, last_page, juz)
       SELECT $1, s, a, p, lp, j FROM unnest($2::int[], $3::int[], $4::int[], $5::int[], $6::int[]) AS t(s, a, p, lp, j)`,
      [id, rows.map((r) => r.surah), rows.map((r) => r.ayah), rows.map((r) => r.page), rows.map((r) => r.last_page), rows.map((r) => r.juz)],
    );
    const L = data.ayahLines;
    await c.query('DELETE FROM ayah_lines WHERE edition_id = $1', [id]);
    await c.query(
      `INSERT INTO ayah_lines (edition_id, surah, ayah, start_page, start_line, end_page, end_line)
       SELECT $1, s, a, sp, sl, ep, el FROM unnest($2::int[], $3::int[], $4::int[], $5::int[], $6::int[], $7::int[]) AS t(s, a, sp, sl, ep, el)`,
      [id, L.map((r) => r.surah), L.map((r) => r.ayah), L.map((r) => r.start_page), L.map((r) => r.start_line), L.map((r) => r.end_page), L.map((r) => r.end_line)],
    );
    await c.query('DELETE FROM page_lines WHERE edition_id = $1', [id]);
    await c.query(
      `INSERT INTO page_lines (edition_id, page, line, type) SELECT $1, p, l, ty FROM unnest($2::int[], $3::int[], $4::text[]) AS t(p, l, ty)`,
      [id, data.pageLines.map((r) => r.page), data.pageLines.map((r) => r.line), data.pageLines.map((r) => r.type)],
    );
    const D = data.divisions;
    await c.query('DELETE FROM edition_divisions WHERE edition_id = $1', [id]);
    await c.query(
      `INSERT INTO edition_divisions (edition_id, thumn, surah, ayah, page, line)
       SELECT $1, n, s, a, p, l FROM unnest($2::int[], $3::int[], $4::int[], $5::int[], $6::int[]) AS t(n, s, a, p, l)`,
      [id, D.map((r) => r.thumn), D.map((r) => r.surah), D.map((r) => r.ayah), D.map((r) => r.page), D.map((r) => r.line)],
    );
    await c.query('COMMIT');
  } catch (err) {
    await c.query('ROLLBACK');
    throw err;
  } finally {
    c.release();
  }
}
