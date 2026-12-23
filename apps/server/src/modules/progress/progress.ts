import { effectiveEvents, type Pair, type RangeEvent } from './next-range.js';

/** A student's standing, computed from their events (FR-036, US5). Pure. */
export type ProgressAyah = { surah: number; ayah: number; page: number };
export type ProgressAttendance = { date: string; slot: number; status: 'present' | 'absent' | 'late' | 'excused' };
export type Progress = {
  last_new: Pair | null;
  total_pages: number;
  solid_pages: number;
  struggling_reason: string | null;
};

const REPEAT_UP_TO_GRADE = 2;
const SOLID_FROM_GRADE = 4;
const IN_A_ROW = 3;
const round = (n: number) => Math.round(n * 100) / 100;

/**
 * An ayah is memorised once a `new` recitation of it was graded above 2, or it was reviewed. It is solid when
 * the latest review that covered it was graded 4 or 5. Pages are fractions: each ayah weighs its share of its page.
 */
export function computeProgress(ayahs: ProgressAyah[], events: RangeEvent[], attendance: ProgressAttendance[]): Progress {
  const at = new Map(ayahs.map((a, i) => [`${a.surah}:${a.ayah}`, i]));
  const onPage = new Map<number, number>();
  for (const a of ayahs) onPage.set(a.page, (onPage.get(a.page) ?? 0) + 1);

  const effective = effectiveEvents(events);
  const memorised = new Set<number>();
  const review = new Map<number, number>();
  let lastNew: Pair | null = null;
  for (const e of effective) {
    if (e.type === 'new') lastNew = e.to;
    if (e.type === 'new' && e.grade <= REPEAT_UP_TO_GRADE) continue;
    const from = at.get(`${e.from[0]}:${e.from[1]}`);
    const to = at.get(`${e.to[0]}:${e.to[1]}`);
    if (from === undefined || to === undefined) continue;
    for (let i = from; i <= to; i++) {
      memorised.add(i);
      if (e.type !== 'new') review.set(i, e.grade);
    }
  }
  const pages = (indexes: Iterable<number>) => {
    let sum = 0;
    for (const i of indexes) sum += 1 / onPage.get(ayahs[i].page)!;
    return round(sum);
  };

  const reasons: string[] = [];
  const recent = effective.slice(-IN_A_ROW);
  if (recent.length === IN_A_ROW && recent.every((e) => e.grade < 3)) reasons.push('low_grades');
  const absentDays = new Map<string, boolean>();
  for (const a of attendance) absentDays.set(a.date, (absentDays.get(a.date) ?? true) && a.status === 'absent');
  const lastDays = [...absentDays.keys()].sort().slice(-IN_A_ROW);
  if (lastDays.length === IN_A_ROW && lastDays.every((d) => absentDays.get(d))) reasons.push('absence');

  return {
    last_new: lastNew,
    total_pages: pages(memorised),
    solid_pages: pages([...memorised].filter((i) => (review.get(i) ?? 0) >= SOLID_FROM_GRADE)),
    struggling_reason: reasons.join(',') || null,
  };
}

/** A range as [from surah, from ayah, to surah, to ayah]. */
export type Range4 = [number, number, number, number];

/**
 * What a student has memorised, and what of it is solid, as `surah:ayah` ranges that do not depend on any
 * edition's pages. Same rules as `computeProgress`. Ranges are cut where the edition's ayah order is not contiguous.
 */
export function memorisedRanges(ayahs: ProgressAyah[], events: RangeEvent[]): { memorised: Range4[]; solid: Range4[] } {
  const at = new Map(ayahs.map((a, i) => [`${a.surah}:${a.ayah}`, i]));
  const memorised = new Set<number>();
  const review = new Map<number, number>();
  for (const e of effectiveEvents(events)) {
    if (e.type === 'new' && e.grade <= REPEAT_UP_TO_GRADE) continue;
    const from = at.get(`${e.from[0]}:${e.from[1]}`);
    const to = at.get(`${e.to[0]}:${e.to[1]}`);
    if (from === undefined || to === undefined) continue;
    for (let i = from; i <= to; i++) {
      memorised.add(i);
      if (e.type !== 'new') review.set(i, e.grade);
    }
  }
  const toRanges = (set: Set<number>): Range4[] => {
    const sorted = [...set].sort((a, b) => a - b);
    const out: Range4[] = [];
    for (let k = 0; k < sorted.length; ) {
      let end = k;
      while (end + 1 < sorted.length && sorted[end + 1] === sorted[end]! + 1) end++;
      const a = ayahs[sorted[k]!]!;
      const b = ayahs[sorted[end]!]!;
      out.push([a.surah, a.ayah, b.surah, b.ayah]);
      k = end + 1;
    }
    return out;
  };
  return { memorised: toRanges(memorised), solid: toRanges(new Set([...memorised].filter((i) => (review.get(i) ?? 0) >= SOLID_FROM_GRADE))) };
}

/** Pages these ranges cover under another edition's page layout; ayahs the edition does not have count for nothing. */
export function pagesOf(ayahs: ProgressAyah[], ranges: Range4[]): number {
  const at = new Map(ayahs.map((a, i) => [`${a.surah}:${a.ayah}`, i]));
  const onPage = new Map<number, number>();
  for (const a of ayahs) onPage.set(a.page, (onPage.get(a.page) ?? 0) + 1);
  const covered = new Set<number>();
  for (const [s1, a1, s2, a2] of ranges) {
    const from = at.get(`${s1}:${a1}`);
    const to = at.get(`${s2}:${a2}`);
    if (from === undefined || to === undefined) continue;
    for (let i = from; i <= to; i++) covered.add(i);
  }
  let sum = 0;
  for (const i of covered) sum += 1 / onPage.get(ayahs[i]!.page)!;
  return round(sum);
}
