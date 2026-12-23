import { effectiveEvents, type RangeEvent } from '../progress/next-range.js';
import type { ProgressAyah } from '../progress/progress.js';

/** The school indicators over a period. Pure, so the dashboard and the nightly job count the same way. */
export type IndicatorEvent = RangeEvent & { student_id: string; halaqa_id: string; date: string };
export type IndicatorAttendance = { halaqa_id: string; status: string };

const SUCCESS_FROM_GRADE = 4;
const REPEAT_UP_TO_GRADE = 2;
const ratio = (part: number, whole: number) => (whole ? Math.round((part / whole) * 10000) / 10000 : null);

export function pageWeights(ayahs: ProgressAyah[]) {
  const onPage = new Map<number, number>();
  for (const a of ayahs) onPage.set(a.page, (onPage.get(a.page) ?? 0) + 1);
  const at = new Map(ayahs.map((a, i) => [`${a.surah}:${a.ayah}`, i]));
  const weight = ayahs.map((a) => 1 / onPage.get(a.page)!);
  return { at, weight };
}

/** Corrections are applied first; `events` must hold everything recorded since the period began. */
export function effectiveIn(events: IndicatorEvent[], from: string, to: string): IndicatorEvent[] {
  const byId = new Map(events.map((e) => [e.id, e]));
  return effectiveEvents(events)
    .map((e) => ({ ...byId.get(e.id)!, ...e }))
    .filter((e) => e.date >= from && e.date <= to);
}

export function indicators(events: IndicatorEvent[], attendance: IndicatorAttendance[], pages: ReturnType<typeof pageWeights>) {
  // Each ayah counts once per student, however often it was recited.
  const fresh = new Map<string, Set<number>>();
  let reviews = 0;
  let passed = 0;
  for (const e of events) {
    if (e.type !== 'new') {
      reviews++;
      if (e.grade >= SUCCESS_FROM_GRADE) passed++;
      continue;
    }
    if (e.grade <= REPEAT_UP_TO_GRADE) continue;
    const from = pages.at.get(`${e.from[0]}:${e.from[1]}`);
    const to = pages.at.get(`${e.to[0]}:${e.to[1]}`);
    if (from === undefined || to === undefined) continue;
    let set = fresh.get(e.student_id);
    if (!set) fresh.set(e.student_id, (set = new Set()));
    for (let i = from; i <= to; i++) set.add(i);
  }
  let newPages = 0;
  for (const set of fresh.values()) for (const i of set) newPages += pages.weight[i];
  const counted = attendance.filter((a) => a.status !== 'excused');
  return {
    attendance_rate: ratio(counted.filter((a) => a.status !== 'absent').length, counted.length),
    new_pages: Math.round(newPages * 100) / 100,
    review_success_rate: ratio(passed, reviews),
  };
}
