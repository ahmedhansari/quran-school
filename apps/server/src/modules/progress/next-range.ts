import type {
  AyahLine,
  AyahRow,
  Division,
  PageLine,
} from '../mushaf/mushaf-data.js';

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
  /** Used only when `daily_new_ayahs` is empty: text lines of the mushaf page (half a face is about 7 or 8). */
  daily_new_lines?: number | null;
  /** Used only when both of the above are empty: the new amount in thumns (1 thumn, 2 quarter, 4 half hizb, 8 hizb). */
  daily_new_thumns?: number | null;
  minor_review_pages: number;
  major_review_juz: number;
  /** Major review amount in thumns (1 thumn, 2 quarter, 4 half hizb, 8 hizb, 16 juz). When above 0 it replaces `major_review_juz`. */
  major_review_thumns?: number | null;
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
export type Mushaf = {
  counts: number[];
  ayahs?: AyahRow[];
  divisions?: Division[];
  ayahLines?: AyahLine[];
  pageLines?: PageLine[];
};
export type Range = { from: Pair; to: Pair };

const PAGES_PER_JUZ = 20;
const LINES_PER_PAGE = 15;
const SURAHS = 114;
const REPEAT_UP_TO_GRADE = 2;
const key = (p: Pair) => `${p[0]}:${p[1]}`;

const byTime = (a: RangeEvent, b: RangeEvent) =>
  a.recorded_at < b.recorded_at
    ? -1
    : a.recorded_at > b.recorded_at
      ? 1
      : a.id < b.id
        ? -1
        : a.id > b.id
          ? 1
          : 0;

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
  return sorted
    .filter((e) => e.type !== 'correction')
    .map((e) => {
      const c = latest.get(e.id);
      return c ? { ...e, from: c.from, to: c.to, grade: c.grade } : e;
    });
}

const lastOf = (events: RangeEvent[], type: EventType) =>
  [...events].reverse().find((e) => e.type === type);

/** The ayah after `p` in the plan's direction (surahs ascend for forward and descend for backward; ayahs always ascend). */
function successor(
  m: Mushaf,
  p: Pair,
  direction: Plan['direction'],
): Pair | null {
  const [s, a] = p;
  if (a < (m.counts[s] ?? 0)) return [s, a + 1];
  if (direction === 'forward') return s < SURAHS ? [s + 1, 1] : null;
  return s > 1 ? [s - 1, 1] : null;
}

function nextNew(m: Mushaf, plan: Plan, events: RangeEvent[]): Range | null {
  const n = plan.daily_new_ayahs;
  const lines = plan.daily_new_lines;
  const thumns = plan.daily_new_thumns;
  const byAyahs = !!n && n >= 1;
  const byThumns = !byAyahs && !!thumns && thumns >= 1;
  if (!byAyahs && !byThumns && !(lines && lines >= 1)) return null;
  const last = lastOf(events, 'new');
  if (last && last.grade <= REPEAT_UP_TO_GRADE)
    return { from: last.from, to: last.to };
  const from = last ? successor(m, last.to, plan.direction) : plan.start;
  if (!from) return null;
  if (byThumns) return newByThumns(m, plan, from, thumns as number);
  if (!byAyahs) return newByLines(m, plan, from, lines as number);
  let to = from;
  if (plan.direction === 'backward') {
    // a range never runs from a higher surah to a lower one, so a backward day stops at the end of its surah
    to = [from[0], Math.min(from[1] + (n as number) - 1, m.counts[from[0]])];
  } else {
    for (let i = 1; i < (n as number); i++) {
      const next = successor(m, to, 'forward');
      if (!next) break;
      to = next;
    }
  }
  return { from, to };
}

/**
 * A day measured in thumns: it ends where thumn (holder + n) begins, as for major reviews, and a backward day also stops at
 * the end of its surah. Null when the edition has no divisions or ayah pages.
 */
function newByThumns(
  m: Mushaf,
  plan: Plan,
  from: Pair,
  thumns: number,
): Range | null {
  const { rows, at } = index(m);
  const fromAt = at(from);
  if (fromAt === undefined) return null;
  const endAt = thumnWindowEnd(m, at, fromAt, thumns);
  if (endAt === null) return null;
  let to = pair(rows[Math.max(endAt, fromAt)]);
  if (plan.direction === 'backward' && to[0] !== from[0])
    to = [from[0], m.counts[from[0]]];
  return { from, to };
}

/**
 * A day measured in text lines: the window is `lines` text lines long, counted from the line the first ayah begins on
 * (surah headers and basmalah lines are not text lines), and takes every ayah that begins inside it, whole.
 * Backward days also stop at the end of their surah. Null when the edition has no line data.
 */
function newByLines(
  m: Mushaf,
  plan: Plan,
  from: Pair,
  lines: number,
): Range | null {
  if (!m.ayahLines || !m.pageLines) return null;
  const nonText = m.pageLines
    .map((l) => (l.page - 1) * LINES_PER_PAGE + l.line)
    .sort((x, y) => x - y);
  const ordinal = (page: number, line: number) => {
    const abs = (page - 1) * LINES_PER_PAGE + line;
    let lo = 0;
    let hi = nonText.length;
    while (lo < hi) {
      const mid = (lo + hi) >> 1;
      if (nonText[mid] < abs) lo = mid + 1;
      else hi = mid;
    }
    return abs - lo;
  };
  const start = new Map(
    m.ayahLines.map((l) => [
      key([l.surah, l.ayah]),
      ordinal(l.start_page, l.start_line),
    ]),
  );
  const first = start.get(key(from));
  if (first === undefined) return null;
  const lastLine = first + lines - 1;
  let to = from;
  for (;;) {
    const next = successor(m, to, plan.direction);
    if (!next || (plan.direction === 'backward' && next[0] !== to[0])) break;
    const at = start.get(key(next));
    if (at === undefined || at > lastLine) break;
    to = next;
  }
  return { from, to };
}

function index(m: Mushaf) {
  const rows = m.ayahs ?? [];
  const at = new Map(rows.map((r, i) => [`${r.surah}:${r.ayah}`, i]));
  return { rows, at: (p: Pair) => at.get(key(p)) };
}
const pair = (r: AyahRow): Pair => [r.surah, r.ayah];

/**
 * The memorised area as ayah indexes into `m.ayahs`, first to last, or null when nothing is memorised yet.
 * Forward: from the plan start to the ayah last learned. Backward (Ahmed's rule): from the first surah after the one being
 * learned (the surah just finished counts too) up to the end of the start surah, which is An-Nas for a normal plan.
 */
function memorisedArea(
  m: Mushaf,
  plan: Plan,
  events: RangeEvent[],
): { startAt: number; endAt: number } | null {
  const last = lastOf(events, 'new');
  if (!last) return null;
  const { rows, at } = index(m);
  if (plan.direction === 'forward') {
    const startAt = at(plan.start);
    const endAt = at(last.to);
    return startAt === undefined || endAt === undefined || endAt < startAt
      ? null
      : { startAt, endAt };
  }
  const [surah, ayah] = last.to;
  const finished = ayah >= (m.counts[surah] ?? Number.POSITIVE_INFINITY);
  const first = finished ? surah : surah + 1;
  const endSurah = plan.start[0];
  if (first > endSurah) return null;
  const startAt = at([first, 1]);
  const endAt = at([endSurah, m.counts[endSurah] ?? 0]);
  return startAt === undefined || endAt === undefined || endAt < startAt
    ? null
    : { startAt, endAt: Math.min(endAt, rows.length - 1) };
}

/**
 * The last `minor_review_pages` pages memorised. Forward: ending at the ayah last learned. Backward: the pages nearest the
 * surah being learned, since the newest memorisation sits at the front of the area.
 */
function nextMinor(m: Mushaf, plan: Plan, events: RangeEvent[]): Range | null {
  const area =
    plan.minor_review_pages >= 1 ? memorisedArea(m, plan, events) : null;
  if (!area) return null;
  const { rows } = index(m);
  const { startAt, endAt } = area;
  if (plan.direction === 'backward') {
    const lastPage = rows[startAt].page + plan.minor_review_pages - 1;
    let toAt = startAt;
    while (toAt + 1 <= endAt && rows[toAt + 1].last_page <= lastPage) toAt++;
    return { from: pair(rows[startAt]), to: pair(rows[toAt]) };
  }
  const firstPage = Math.max(
    rows[startAt].page,
    rows[endAt].last_page - plan.minor_review_pages + 1,
  );
  const fromAt = Math.max(
    rows.findIndex((r) => r.last_page >= firstPage),
    startAt,
  );
  return { from: pair(rows[fromAt]), to: pair(rows[endAt]) };
}

/**
 * `major_review_juz` juz (20 pages each) after where the last major review ended, wrapping at the end of the memorised area.
 * The same cycle serves both directions: it only differs in where the area lies.
 */
function nextMajor(m: Mushaf, plan: Plan, events: RangeEvent[]): Range | null {
  const thumns = plan.major_review_thumns ?? 0;
  const juz = plan.major_review_juz;
  const area = thumns > 0 || juz > 0 ? memorisedArea(m, plan, events) : null;
  if (!area) return null;
  const { rows, at } = index(m);
  const { startAt, endAt } = area;
  const prior = lastOf(events, 'major_review');
  let fromAt = startAt;
  if (prior) {
    const priorAt = at(prior.to);
    if (priorAt !== undefined && priorAt + 1 <= endAt && priorAt + 1 > startAt)
      fromAt = priorAt + 1;
  }
  let toAt = fromAt;
  if (thumns > 0) {
    const t = thumnWindowEnd(m, at, fromAt, thumns);
    if (t === null) return null;
    toAt = t;
  } else {
    const pages = Math.ceil(Math.round(juz * PAGES_PER_JUZ * 1000) / 1000);
    const lastPage = rows[fromAt].page + pages - 1;
    while (toAt + 1 < rows.length && rows[toAt + 1].page <= lastPage) toAt++;
  }
  return { from: pair(rows[fromAt]), to: pair(rows[Math.min(toAt, endAt)]) };
}

/**
 * Last ayah index of a window of `n` thumns that starts inside the thumn holding ayah `fromAt`: it ends where thumn
 * (holder + n) begins, so a window beginning mid-thumn is shorter, and the last thumn runs to the end of the mushaf.
 * Null when the edition has no divisions. Thumns are unequal in length, which is why this counts thumns, not pages.
 */
function thumnWindowEnd(
  m: Mushaf,
  at: (p: Pair) => number | undefined,
  fromAt: number,
  n: number,
): number | null {
  const starts = (m.divisions ?? [])
    .slice()
    .sort((a, b) => a.thumn - b.thumn)
    .map((d) => at([d.surah, d.ayah]));
  if (starts.length === 0 || starts.some((x) => x === undefined)) return null;
  const idx = starts as number[];
  let holder = 0;
  while (holder + 1 < idx.length && idx[holder + 1] <= fromAt) holder++;
  const next = idx[holder + n];
  return next === undefined ? (m.ayahs?.length ?? 0) - 1 : next - 1;
}

export function suggestNextRange(
  m: Mushaf,
  plan: Plan,
  events: RangeEvent[],
  type: SuggestType,
): Range | null {
  const effective = effectiveEvents(events);
  if (type === 'new') return nextNew(m, plan, effective);
  if (!m.ayahs) return null;
  return type === 'minor_review'
    ? nextMinor(m, plan, effective)
    : nextMajor(m, plan, effective);
}
