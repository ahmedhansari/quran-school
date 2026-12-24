import { describe, expect, it } from 'vitest';
import { computeProgress, type ProgressAttendance } from '../../src/modules/progress/progress.js';
import type { RangeEvent } from '../../src/modules/progress/next-range.js';

// Two pages: page 1 holds surah 1 ayahs 1-4, page 2 holds 1:5-6.
const ayahs = [1, 2, 3, 4, 5, 6].map((ayah) => ({ surah: 1, ayah, page: ayah <= 4 ? 1 : 2 }));
let n = 0;
const ev = (type: RangeEvent['type'], from: number, to: number, grade: number, extra: Partial<RangeEvent> = {}): RangeEvent => {
  n++;
  return { id: `e${n}`, type, from: [1, from], to: [1, to], grade, recorded_at: `2026-12-${String(n).padStart(2, '0')}T07:00:00Z`, ...extra };
};
const att = (date: string, status: ProgressAttendance['status'], slot = 1): ProgressAttendance => ({ date, slot, status });

describe('student progress (T223)', () => {
  it('counts pages as fractions of their ayahs', () => {
    const p = computeProgress(ayahs, [ev('new', 1, 2, 4)], []);
    expect(p.total_pages).toBeCloseTo(0.5);
    expect(p.solid_pages).toBe(0);
    expect(p.last_new).toEqual([1, 2]);
  });

  it('a new passage graded 2 or less is not memorised yet', () => {
    expect(computeProgress(ayahs, [ev('new', 1, 4, 2)], []).total_pages).toBe(0);
  });

  it('solid is what the latest review of each ayah graded 4 or 5', () => {
    const p = computeProgress(ayahs, [ev('new', 1, 6, 5), ev('minor_review', 1, 4, 5), ev('major_review', 1, 2, 2)], []);
    expect(p.total_pages).toBeCloseTo(2);
    expect(p.solid_pages).toBeCloseTo(0.5);
  });

  it('a correction replaces the grade it corrects', () => {
    const first = ev('minor_review', 1, 4, 2);
    const fixed = ev('correction', 1, 4, 5, { corrects_event_id: first.id });
    const p = computeProgress(ayahs, [first, fixed], []);
    expect(p.solid_pages).toBeCloseTo(1);
  });

  it('flags three weak recitations in a row, and three absent days in a row', () => {
    const weak = [ev('new', 1, 1, 2), ev('new', 1, 1, 1), ev('new', 1, 1, 2)];
    expect(computeProgress(ayahs, weak, []).struggling_reason).toBe('low_grades');
    expect(computeProgress(ayahs, [...weak, ev('new', 1, 1, 4)], []).struggling_reason).toBeNull();
    const absent = [att('2026-12-01', 'absent'), att('2026-12-02', 'absent'), att('2026-12-03', 'absent')];
    expect(computeProgress(ayahs, [], absent).struggling_reason).toBe('absence');
    expect(computeProgress(ayahs, weak, absent).struggling_reason).toBe('low_grades,absence');
    // Present in one of the day's sessions is not an absent day.
    expect(computeProgress(ayahs, [], [...absent, att('2026-12-03', 'present', 2)]).struggling_reason).toBeNull();
  });
});

describe('memorised ranges, for moving a student between schools (spec 003, module 8)', () => {
  it('lists what is memorised and what is solid as surah:ayah ranges, independent of any edition', async () => {
    const { memorisedRanges, pagesOf } = await import('../../src/modules/progress/progress.js');
    const r = memorisedRanges(ayahs, [ev('new', 1, 6, 4), ev('minor_review', 1, 3, 5)]);
    expect(r.memorised).toEqual([[1, 1, 1, 6]]);
    expect(r.solid).toEqual([[1, 1, 1, 3]]);
    // The same ranges weigh differently under another edition: here page 1 ends after ayah 2.
    const other = [1, 2, 3, 4, 5, 6].map((ayah) => ({ surah: 1, ayah, page: ayah <= 2 ? 1 : ayah <= 4 ? 2 : 3 }));
    expect(pagesOf(other, r.solid)).toBeCloseTo(1.5); // ayahs 1-2 fill page 1; ayah 3 is half of page 2
    expect(pagesOf(ayahs, r.memorised)).toBeCloseTo(2);
  });
});
