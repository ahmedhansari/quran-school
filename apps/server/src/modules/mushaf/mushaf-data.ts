import { readFileSync } from 'node:fs';
import { join } from 'node:path';

/** packages/quran-data, resolved the same way from src/ (tests) and dist/ (production): both sit five levels below the repo root. */
export const DATA_DIR = process.env.QURAN_DATA_DIR ?? join(import.meta.dirname, '..', '..', '..', '..', '..', 'packages', 'quran-data');

export type SurahCount = { surah: number; ayah_count: number };
export type PageRange = { page: number; first_surah: number; first_ayah: number; last_surah: number; last_ayah: number };
export type JuzStart = { juz: number; page: number; surah: number; ayah: number };
export type AyahLine = { surah: number; ayah: number; start_page: number; start_line: number; end_page: number; end_line: number };
export type PageLine = { page: number; line: number; type: string };
export type Division = { thumn: number; surah: number; ayah: number; page: number; line: number };
export type Edition = { surahs: SurahCount[]; pages: PageRange[]; juz: JuzStart[]; names: string[]; ayahLines: AyahLine[]; pageLines: PageLine[]; divisions: Division[] };
/** `page` is where the ayah starts; `last_page` where it ends (different only for an ayah split across two pages). */
export type AyahRow = { surah: number; ayah: number; page: number; last_page: number; juz: number };
export type Ref = { surah: number; ayah: number };

function parseCsv(path: string): Record<string, string>[] {
  const [head, ...lines] = readFileSync(path, 'utf8').replace(/^﻿/, '').split(/\r?\n/).filter((l) => l.trim());
  const cols = head.split(',');
  return lines.map((l) => Object.fromEntries(l.split(',').map((v, i) => [cols[i], v.trim()])));
}
const int = (v: string) => Number.parseInt(v, 10);

export function loadEdition(code: string, dir = DATA_DIR): Edition {
  const ed = join(dir, code);
  return {
    surahs: parseCsv(join(ed, 'surahs.csv')).map((r) => ({ surah: int(r.surah), ayah_count: int(r.ayah_count) })),
    pages: parseCsv(join(ed, 'pages.csv')).map((r) => ({
      page: int(r.page), first_surah: int(r.first_surah), first_ayah: int(r.first_ayah), last_surah: int(r.last_surah), last_ayah: int(r.last_ayah),
    })),
    juz: parseCsv(join(ed, 'juz_starts.csv')).map((r) => ({ juz: int(r.juz), page: int(r.page), surah: int(r.surah), ayah: int(r.ayah) })),
    names: parseCsv(join(dir, 'surah_names.csv')).map((r) => r.name_ar),
    ayahLines: parseCsv(join(ed, 'ayah_lines.csv')).map((r) => ({
      surah: int(r.surah), ayah: int(r.ayah), start_page: int(r.start_page), start_line: int(r.start_line), end_page: int(r.end_page), end_line: int(r.end_line),
    })),
    pageLines: parseCsv(join(ed, 'page_lines.csv')).map((r) => ({ page: int(r.page), line: int(r.line), type: r.type })),
    divisions: parseCsv(join(ed, 'divisions.csv')).map((r) => ({ thumn: int(r.thumn), surah: int(r.surah), ayah: int(r.ayah), page: int(r.page), line: int(r.line) })),
  };
}

const before = (a: Ref, b: Ref) => a.surah < b.surah || (a.surah === b.surah && a.ayah < b.ayah);

/** Expands the per-page first/last ayah table into one row per ayah. */
export function buildAyahPages(ed: Edition): AyahRow[] {
  const count = new Map(ed.surahs.map((s) => [s.surah, s.ayah_count]));
  const rows = new Map<string, AyahRow>();
  const order: AyahRow[] = [];
  for (const p of ed.pages) {
    let s = p.first_surah;
    let a = p.first_ayah;
    for (;;) {
      const key = `${s}:${a}`;
      const seen = rows.get(key);
      if (seen) seen.last_page = p.page;
      else {
        const row = { surah: s, ayah: a, page: p.page, last_page: p.page, juz: 0 };
        rows.set(key, row);
        order.push(row);
      }
      if (s === p.last_surah && a === p.last_ayah) break;
      if (a < (count.get(s) ?? 0)) a++;
      else { s++; a = 1; }
    }
  }
  const starts = [...ed.juz].sort((x, y) => x.juz - y.juz);
  for (const r of order) r.juz = starts.filter((j) => !before(r, j)).length;
  return order;
}

/** Looks pages up by ayah; the app and the server both use this logic. */
export class AyahPageIndex {
  private readonly by = new Map<string, AyahRow>();
  constructor(rows: AyahRow[]) {
    for (const r of rows) this.by.set(`${r.surah}:${r.ayah}`, r);
  }
  private row(surah: number, ayah: number) {
    const r = this.by.get(`${surah}:${ayah}`);
    if (!r) throw new Error(`Unknown ayah ${surah}:${ayah}`);
    return r;
  }
  pageOf(surah: number, ayah: number) {
    return this.row(surah, ayah).page;
  }
  lastPageOf(surah: number, ayah: number) {
    return this.row(surah, ayah).last_page;
  }
  /** Every page a recitation from `from` to `to` (inclusive) touches. */
  pagesBetween(from: Ref, to: Ref): number[] {
    if (before(to, from)) throw new Error('Invalid range: the end is before the start');
    const first = this.pageOf(from.surah, from.ayah);
    const last = this.lastPageOf(to.surah, to.ayah);
    return Array.from({ length: last - first + 1 }, (_, i) => first + i);
  }
}

/** Quarter, half-hizb, hizb and juz that a thumn (1..480) belongs to: 2 thumns per quarter, 4 per half-hizb, 8 per hizb, 16 per juz. */
export function divisionLevels(thumn: number) {
  const i = thumn - 1;
  return { quarter: Math.floor(i / 2) + 1, half_hizb: Math.floor(i / 4) + 1, hizb: Math.floor(i / 8) + 1, juz: Math.floor(i / 16) + 1 };
}
