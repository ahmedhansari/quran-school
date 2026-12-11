import type { AyahRow } from '../mushaf/mushaf-data.js';

/**
 * Suggests the next recitation range (FR-031). Pure and free of I/O: the Dart twin in
 * apps/app/lib/core/progress/next_range.dart must give the same answers, and both are held to
 * packages/quran-data/test-cases/next-range.json. The rules are written in specs/002-daily-record/plan.md.
 */
export type Pair = [number, number];
export type EventType = 'new' | 'minor_review' | 'major_review' | 'correction';
export type SuggestType = Exclude<EventType, 'correction'>;
export type Plan = {
  direction: 'forward' | 'backward';
  start: Pair;
  daily_new_ayahs: number | null;
  minor_review_pages: number;
  major_review_juz: number;
};
export type RangeEvent = {
  id: string;
  type: EventType;
  from: Pair;
  to: Pair;
  grade: number;
  recorded_at: string;
  corrects_event_id?: string | null;
};
/** `counts[surah]` is the ayah count (index 0 unused). `ayahs`, one row per ayah in mushaf order, is needed only for reviews. */
export type Mushaf = { counts: number[]; ayahs?: AyahRow[] };
export type Range = { from: Pair; to: Pair };

const PAGES_PER_JUZ = 20;
const SURAHS = 114;
const REPEAT_UP_TO_GRADE = 2;
const key = (p: Pair) => `${p[0]}:${p[1]}`;

const byTime = (a: RangeEvent, b: RangeEvent) => (a.recorded_at < b.recorded_at ? -1 : a.recorded_at > b.recorded_at ? 1 : a.id < b.id ? -1 : a.id > b.id ? 1 : 0);

/**
 * Events with corrections applied: a correction replaces the range and grade of the event it points to
 * (following chains back to the original); the latest correction wins; one pointing at nothing is ignored.
 */
export function effectiveEvents(events: RangeEvent[]): RangeEvent[] {
  const sorted = [...events].sort(byTime);
  const byId = new Map(sorted.map((e) => [e.id, e]));
  const root = (e: RangeEvent): RangeEvent | null => {
    let cur: RangeEvent | undefined = e;
    for (let i = 0; i < 50 && cur; i++) {
      if (cur.type !== 'correction') return cur;
      cur = cur.corrects_event_id ? byId.get(cur.corrects_event_id) : undefined;
    }
    return null;
  };
  const latest = new Map<string, RangeEvent>();
  for (const e of sorted) {
    if (e.type !== 'correction') continue;
    const r = root(e);
    if (r) latest.set(r.id, e);
  }
  return sorted.filter((e) => e.type !== 'correction').map((e) => {
    const c = latest.get(e.id);
    return c ? { ...e, from: c.from, to: c.to, grade: c.grade } : e;
  });
}

const lastOf = (events: RangeEvent[], type: EventType) => [...events].reverse().find((e) => e.type === type);

/** The ayah after `p` in the plan's direction (surahs ascend for forward and descend for backward; ayahs always ascend). */
function successor(m: Mushaf, p: Pair, direction: Plan['direction']): Pair | null {
  const [s, a] = p;
  if (a < (m.counts[s] ?? 0)) return [s, a + 1];
  if (direction === 'forward') return s < SURAHS ? [s + 1, 1] : null;
  return s > 1 ? [s - 1, 1] : null;
}

function nextNew(m: Mushaf, plan: Plan, events: RangeEvent[]): Range | null {
  const n = plan.daily_new_ayahs;
  if (!n || n < 1) return null; // a plan given in lines needs a lines table: see spec [NEEDS CLARIFICATION]
  const last = lastOf(events, 'new');
  if (last && last.grade <= REPEAT_UP_TO_GRADE) return { from: last.from, to: last.to };
  const from = last ? successor(m, last.to, plan.direction) : plan.start;
  if (!from) return null;
  let to = from;
  if (plan.direction === 'backward') {
    // a range never runs from a higher surah to a lower one, so a backward day stops at the end of its surah
    to = [from[0], Math.min(from[1] + n - 1, m.counts[from[0]])];
  } else {
    for (let i = 1; i < n; i++) {
      const next = successor(m, to, 'forward');
      if (!next) break;
      to = next;
    }
  }
  return { from, to };
}

function index(m: Mushaf) {
  const rows = m.ayahs ?? [];
  const at = new Map(rows.map((r, i) => [`${r.surah}:${r.ayah}`, i]));
  return { rows, at: (p: Pair) => at.get(key(p)) };
}
const pair = (r: AyahRow): Pair => [r.surah, r.ayah];

/** The last `minor_review_pages` pages memorised, ending at the ayah last learned (forward plans). */
function nextMinor(m: Mushaf, plan: Plan, events: RangeEvent[]): Range | null {
  const last = lastOf(events, 'new');
  if (!last || plan.direction !== 'forward' || plan.minor_review_pages < 1) return null;
  const { rows, at } = index(m);
  const startAt = at(plan.start);
  const endAt = at(last.to);
  if (startAt === undefined || endAt === undefined || endAt < startAt) return null;
  const firstPage = Math.max(rows[startAt].page, rows[endAt].last_page - plan.minor_review_pages + 1);
  let fromAt = rows.findIndex((r) => r.last_page >= firstPage);
  fromAt = Math.max(fromAt, startAt);
  return { from: pair(rows[fromAt]), to: last.to };
}

/** `major_review_juz` juz (20 pages each) after where the last major review ended, wrapping at the memorised end (forward plans). */
function nextMajor(m: Mushaf, plan: Plan, events: RangeEvent[]): Range | null {
  const last = lastOf(events, 'new');
  const juz = plan.major_review_juz;
  if (!last || plan.direction !== 'forward' || !(juz > 0)) return null;
  const { rows, at } = index(m);
  const startAt = at(plan.start);
  const endAt = at(last.to);
  if (startAt === undefined || endAt === undefined || endAt < startAt) return null;
  const prior = lastOf(events, 'major_review');
  let fromAt = startAt;
  if (prior) {
    const priorAt = at(prior.to);
    if (priorAt !== undefined && priorAt + 1 <= endAt && priorAt + 1 > startAt) fromAt = priorAt + 1;
  }
  const pages = Math.ceil(Math.round(juz * PAGES_PER_JUZ * 1000) / 1000);
  const lastPage = rows[fromAt].page + pages - 1;
  let toAt = fromAt;
  while (toAt + 1 < rows.length && rows[toAt + 1].page <= lastPage) toAt++;
  return { from: pair(rows[fromAt]), to: pair(rows[Math.min(toAt, endAt)]) };
}

export function suggestNextRange(m: Mushaf, plan: Plan, events: RangeEvent[], type: SuggestType): Range | null {
  const effective = effectiveEvents(events);
  if (type === 'new') return nextNew(m, plan, effective);
  if (!m.ayahs) return null;
  return type === 'minor_review' ? nextMinor(m, plan, effective) : nextMajor(m, plan, effective);
}
