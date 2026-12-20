import { describe, expect, it } from 'vitest';
import { AyahPageIndex, buildAyahPages, divisionLevels, loadEdition } from '../../src/modules/mushaf/mushaf-data.js';

// T051: the numbers come from the reviewed extraction of the printed Libyan Awqaf mushaf (Qalun, 602 pages).
const edition = loadEdition('qalun-libya');
const rows = buildAyahPages(edition);
const index = new AyahPageIndex(rows);

describe('Qalun mushaf data', () => {
  it('has 114 surahs, 6,214 ayahs and 602 pages', () => {
    expect(edition.surahs).toHaveLength(114);
    expect(edition.surahs.reduce((n, s) => n + s.ayah_count, 0)).toBe(6214);
    expect(edition.pages).toHaveLength(602);
    expect(rows).toHaveLength(6214);
  });

  it('numbers every ayah of every surah exactly once, with a name for each surah', () => {
    const keys = new Set(rows.map((r) => `${r.surah}:${r.ayah}`));
    expect(keys.size).toBe(6214);
    for (const s of edition.surahs) {
      for (let a = 1; a <= s.ayah_count; a++) expect(keys.has(`${s.surah}:${a}`)).toBe(true);
    }
    expect(edition.names).toHaveLength(114);
    expect(edition.names[0]).toBe('الفاتحة');
    expect(edition.names[113]).toBe('الناس');
  });

  it('puts known ayahs on their printed pages', () => {
    const page = (s: number, a: number) => index.pageOf(s, a);
    expect(page(1, 1)).toBe(1);
    expect(page(1, 7)).toBe(1);
    expect(page(2, 1)).toBe(2);
    expect(page(2, 255)).toBe(43); // ayat al-kursi
    expect(page(9, 1)).toBe(187); // at-Tawbah
    expect(page(18, 1)).toBe(293);
    expect(page(36, 1)).toBe(440);
    expect(page(112, 1)).toBe(602);
    expect(page(114, 6)).toBe(602);
  });

  it('records the page where a split ayah starts and the page where it ends', () => {
    expect(index.lastPageOf(2, 218)).toBe(35);
    expect(index.pageOf(2, 218)).toBe(34);
    expect(index.pageOf(24, 36)).toBe(354);
    expect(index.lastPageOf(24, 36)).toBe(355);
    expect(index.pageOf(24, 42)).toBe(355);
    expect(index.lastPageOf(24, 42)).toBe(356);
    expect(index.lastPageOf(2, 255)).toBe(43); // not split
  });

  it('pages never go backwards and juz runs 1..30', () => {
    for (let i = 1; i < rows.length; i++) {
      expect(rows[i].page).toBeGreaterThanOrEqual(rows[i - 1].page);
      expect(rows[i].juz).toBeGreaterThanOrEqual(rows[i - 1].juz);
      expect(rows[i].last_page).toBeGreaterThanOrEqual(rows[i].page);
    }
    expect(rows[0].juz).toBe(1);
    expect(rows[rows.length - 1].juz).toBe(30);
    expect(new Set(rows.map((r) => r.juz)).size).toBe(30);
  });

  it("starts each juz at the printed ayah (this mushaf's Dani count: juz 22 begins at 33:35)", () => {
    const juzOf = (s: number, a: number) => rows.find((r) => r.surah === s && r.ayah === a)!.juz;
    expect(juzOf(2, 140)).toBe(1);
    expect(juzOf(2, 141)).toBe(2);
    expect(juzOf(33, 34)).toBe(21);
    expect(juzOf(33, 35)).toBe(22);
    for (const j of edition.juz) expect(index.pageOf(j.surah, j.ayah)).toBe(j.page);
  });

  it('computes the pages a recitation range touches', () => {
    expect(index.pagesBetween({ surah: 2, ayah: 253 }, { surah: 2, ayah: 257 })).toEqual([42, 43]);
    expect(index.pagesBetween({ surah: 1, ayah: 1 }, { surah: 1, ayah: 7 })).toEqual([1]);
    // a range that ends on a split ayah includes the page where that ayah finishes
    expect(index.pagesBetween({ surah: 2, ayah: 214 }, { surah: 2, ayah: 218 })).toEqual([34, 35]);
    expect(index.pagesBetween({ surah: 1, ayah: 1 }, { surah: 114, ayah: 6 })).toHaveLength(602);
  });

  it('rejects an unknown ayah or a reversed range', () => {
    expect(() => index.pageOf(2, 286)).toThrow(/2:286/);
    expect(() => index.pageOf(115, 1)).toThrow();
    expect(() => index.pagesBetween({ surah: 3, ayah: 1 }, { surah: 2, ayah: 1 })).toThrow(/range/i);
  });
});

describe('Qalun lines and thumn divisions (phase 2)', () => {
  it('has a line position for every ayah, 337 non-text lines and 480 thumns', () => {
    expect(edition.ayahLines).toHaveLength(6214);
    expect(edition.pageLines).toHaveLength(337);
    expect(edition.divisions).toHaveLength(480);
  });

  it('agrees with the page table: every ayah starts and ends on its pages', () => {
    const byKey = new Map(edition.ayahLines.map((l) => [`${l.surah}:${l.ayah}`, l]));
    for (const r of rows) {
      const l = byKey.get(`${r.surah}:${r.ayah}`)!;
      expect(l.start_page).toBe(r.page);
      expect(l.end_page).toBe(r.last_page);
    }
  });

  it('reads known positions', () => {
    const at = (s: number, a: number) => edition.ayahLines.find((l) => l.surah === s && l.ayah === a)!;
    expect(at(1, 1)).toMatchObject({ start_page: 1, start_line: 2, end_line: 2 });
    expect(at(2, 218)).toMatchObject({ start_page: 34, start_line: 14, end_page: 35, end_line: 3 });
    expect(edition.pageLines).toContainEqual({ page: 1, line: 1, type: 'basmalah' });
    expect(edition.pageLines).toContainEqual({ page: 50, line: 1, type: 'surah_header' });
  });

  it('starts every juz at its verified ayah (thumn 1 + 16k)', () => {
    for (const j of edition.juz) {
      const d = edition.divisions[(j.juz - 1) * 16];
      expect([d.surah, d.ayah]).toEqual([j.surah, j.ayah]);
    }
    expect(edition.divisions[240]).toMatchObject({ thumn: 241, surah: 18, ayah: 75, page: 302, line: 1 });
  });

  it('derives quarter, half-hizb, hizb and juz from the thumn number', () => {
    expect(divisionLevels(1)).toEqual({ quarter: 1, half_hizb: 1, hizb: 1, juz: 1 });
    expect(divisionLevels(9)).toEqual({ quarter: 5, half_hizb: 3, hizb: 2, juz: 1 });
    expect(divisionLevels(17)).toEqual({ quarter: 9, half_hizb: 5, hizb: 3, juz: 2 });
    expect(divisionLevels(480)).toEqual({ quarter: 240, half_hizb: 120, hizb: 60, juz: 30 });
  });
});
