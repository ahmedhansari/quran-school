import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import { DATA_DIR, buildAyahPages, loadEdition } from '../../src/modules/mushaf/mushaf-data.js';
import { type Mushaf, type Pair, type Plan, type RangeEvent, suggestNextRange } from '../../src/modules/progress/next-range.js';

type Case = {
  name: string;
  edition: string;
  type: 'new' | 'minor_review' | 'major_review';
  plan: Plan;
  events: RangeEvent[];
  expect: { from: Pair; to: Pair } | null;
};
type Doc = { version: number; editions: Record<string, { data?: string; surah_counts?: number[] }>; cases: Case[] };

const doc = JSON.parse(readFileSync(join(DATA_DIR, 'test-cases', 'next-range.json'), 'utf8')) as Doc;

function mushaf(code: string): Mushaf {
  const def = doc.editions[code];
  if (def.data) {
    const ed = loadEdition(def.data);
    return { counts: [0, ...ed.surahs.map((s) => s.ayah_count)], ayahs: buildAyahPages(ed), divisions: ed.divisions, ayahLines: ed.ayahLines, pageLines: ed.pageLines };
  }
  return { counts: [0, ...(def.surah_counts ?? [])] };
}

describe('next-range: the shared cases file (T221)', () => {
  it('is a version 1 file with at least 30 cases covering every direction, type and edition', () => {
    expect(doc.version).toBe(1);
    expect(doc.cases.length).toBeGreaterThanOrEqual(30);
    expect(new Set(doc.cases.map((c) => c.type))).toEqual(new Set(['new', 'minor_review', 'major_review']));
    expect(new Set(doc.cases.map((c) => c.plan.direction))).toEqual(new Set(['forward', 'backward']));
    expect(new Set(doc.cases.map((c) => c.edition))).toEqual(new Set(['qalun-libya', 'hafs-counts']));
    expect(doc.cases.some((c) => c.events.some((e) => e.type === 'correction'))).toBe(true);
    expect(doc.cases.some((c) => c.expect === null)).toBe(true);
    expect(new Set(doc.cases.map((c) => c.name)).size).toBe(doc.cases.length);
  });

  it('the Hafs counts really are Hafs (6236 ayahs) and Qalun is not', () => {
    const hafs = doc.editions['hafs-counts'].surah_counts ?? [];
    expect(hafs).toHaveLength(114);
    expect(hafs.reduce((a, b) => a + b, 0)).toBe(6236);
    expect(mushaf('qalun-libya').counts.reduce((a, b) => a + b, 0)).toBe(6214);
  });

  for (const c of doc.cases) {
    it(c.name, () => {
      const got = suggestNextRange(mushaf(c.edition), c.plan, c.events, c.type);
      expect(got).toEqual(c.expect);
    });
  }

  it('does not change the events it is given', () => {
    const c = doc.cases.find((x) => x.events.length > 1) as Case;
    const copy = JSON.stringify(c.events);
    suggestNextRange(mushaf(c.edition), c.plan, c.events, c.type);
    expect(JSON.stringify(c.events)).toBe(copy);
  });
});
