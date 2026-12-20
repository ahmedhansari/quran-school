import { Injectable } from '@nestjs/common';
import { createHash } from 'node:crypto';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';

type Ref = [number, number];
export type Bundle = {
  edition: { code: string; riwayah: string; name: string };
  surahs: { number: number; name_ar: string; ayah_count: number }[];
  pages: { page: number; first: Ref; last: Ref }[];
  juz_starts: { juz: number; surah: number; ayah: number }[];
  /** Flat [start_line, end_line] pairs, one per ayah in surah/ayah order. The pages come from `pages`. */
  ayah_lines: number[];
  /** Non-text lines: [page, line, 'surah_header' | 'basmalah' | 'other']. */
  page_lines: [number, number, string][];
  /** Start of each thumn, index = thumn - 1: [surah, ayah, page, line]. Quarter, hizb and juz are derived from the thumn number. */
  divisions: [number, number, number, number][];
};

const lt = (a: Ref, b: Ref) => a[0] < b[0] || (a[0] === b[0] && a[1] < b[1]);

@Injectable()
export class MushafService {
  constructor(private readonly prisma: PrismaService) {}

  /** Editions that actually have data loaded. */
  async editions() {
    const rows = await this.prisma.client.$queryRaw<{ code: string; riwayah: string; name: string; pages: number }[]>`
      SELECT e.code, e.riwayah, e.name, max(p.last_page)::int AS pages
        FROM mushaf_editions e JOIN ayah_pages p ON p.edition_id = e.id
       GROUP BY e.id ORDER BY e.code`;
    return rows;
  }

  /** Everything the app needs to know where an ayah sits, in a few tens of KB. The app derives ayah → page from the page ranges. */
  async bundle(code: string) {
    const ed = await this.prisma.client.mushafEdition.findUnique({ where: { code } });
    const surahs = ed
      ? await this.prisma.client.$queryRaw<{ number: number; name_ar: string; ayah_count: number }[]>`
          SELECT s.number::int, s.name_ar, es.ayah_count::int FROM edition_surahs es JOIN surahs s ON s.number = es.surah
           WHERE es.edition_id = ${ed.id}::uuid ORDER BY s.number`
      : [];
    if (!ed || !surahs.length) throw new AppError(404, 'NOT_FOUND', 'Unknown mushaf edition');
    const ayahs = await this.prisma.client.$queryRaw<{ surah: number; ayah: number; page: number; last_page: number }[]>`
      SELECT surah::int, ayah::int, page::int, last_page::int FROM ayah_pages WHERE edition_id = ${ed.id}::uuid ORDER BY surah, ayah`;
    const ranges = new Map<number, { first: Ref; last: Ref }>();
    for (const a of ayahs) {
      const at: Ref = [a.surah, a.ayah];
      for (let p = a.page; p <= a.last_page; p++) {
        const r = ranges.get(p);
        if (!r) ranges.set(p, { first: at, last: at });
        else {
          if (lt(at, r.first)) r.first = at;
          if (lt(r.last, at)) r.last = at;
        }
      }
    }
    const juz = await this.prisma.client.editionJuzStart.findMany({ where: { edition_id: ed.id }, orderBy: { juz: 'asc' } });
    const lines = await this.prisma.client.ayahLine.findMany({ where: { edition_id: ed.id }, orderBy: [{ surah: 'asc' }, { ayah: 'asc' }] });
    const pageLines = await this.prisma.client.pageLine.findMany({ where: { edition_id: ed.id }, orderBy: [{ page: 'asc' }, { line: 'asc' }] });
    const divisions = await this.prisma.client.editionDivision.findMany({ where: { edition_id: ed.id }, orderBy: { thumn: 'asc' } });
    const body: Bundle = {
      edition: { code: ed.code, riwayah: ed.riwayah, name: ed.name },
      surahs,
      pages: [...ranges.entries()].sort((x, y) => x[0] - y[0]).map(([page, r]) => ({ page, first: r.first, last: r.last })),
      juz_starts: juz.map((j) => ({ juz: j.juz, surah: j.surah, ayah: j.ayah })),
      ayah_lines: lines.flatMap((l) => [l.start_line, l.end_line]),
      page_lines: pageLines.map((l) => [l.page, l.line, l.type]),
      divisions: divisions.map((d) => [d.surah, d.ayah, d.page, d.line]),
    };
    const json = JSON.stringify(body);
    return { body, json, etag: `"${createHash('sha256').update(json).digest('hex').slice(0, 32)}"` };
  }
}
