/// Suggests the next recitation range (FR-031). Pure: the twin of
/// apps/server/src/modules/progress/next-range.ts, held to the same cases in
/// packages/quran-data/test-cases/next-range.json. Rules: specs/002-daily-record/plan.md.
library;

/// A position in the mushaf: (surah, ayah).
typedef Ref = (int, int);
typedef Range = ({Ref from, Ref to});
typedef AyahRow = ({int surah, int ayah, int page, int lastPage});
typedef LineStart = ({int page, int line});

const _pagesPerJuz = 20;
const _linesPerPage = 15;
const _surahs = 114;
const _repeatUpToGrade = 2;

class PlanRules {
  const PlanRules({
    required this.backward,
    required this.start,
    this.dailyNewAyahs,
    this.dailyNewLines,
    this.dailyNewThumns,
    this.minorReviewPages = 0,
    this.majorReviewJuz = 0,
    this.majorReviewThumns,
  });

  final bool backward;
  final Ref start;
  final int? dailyNewAyahs;
  final int? dailyNewLines;
  final int? dailyNewThumns;
  final int minorReviewPages;
  final double majorReviewJuz;
  final int? majorReviewThumns;
}

class RangeEvent {
  const RangeEvent({
    required this.id,
    required this.type,
    required this.from,
    required this.to,
    required this.grade,
    required this.recordedAt,
    this.correctsEventId,
  });

  final String id;
  final String type;
  final Ref from;
  final Ref to;
  final int grade;
  final String recordedAt;
  final String? correctsEventId;
}

/// Where every ayah of one edition sits.
class MushafData {
  MushafData({
    required this.counts,
    this.names = const [],
    this.ayahs = const [],
    this.divisions = const [],
    this.ayahStarts = const [],
    this.nonTextLines = const [],
  }) : _at = {for (var i = 0; i < ayahs.length; i++) (ayahs[i].surah, ayahs[i].ayah): i};

  /// From the JSON of `GET /mushaf/editions/:code/bundle`.
  factory MushafData.fromBundle(Map<String, Object?> json) {
    final surahs = (json['surahs'] as List).cast<Map<String, Object?>>();
    final counts = [0, for (final s in surahs) s['ayah_count'] as int];
    List<int> ints(Object? v) => (v as List).cast<int>();

    // Each page lists its first and last ayah; expand to one row per ayah.
    final first = <Ref, int>{};
    final last = <Ref, int>{};
    for (final p in (json['pages'] as List).cast<Map<String, Object?>>()) {
      final page = p['page'] as int;
      final end = ints(p['last']);
      var s = ints(p['first'])[0];
      var a = ints(p['first'])[1];
      while (true) {
        first.putIfAbsent((s, a), () => page);
        last[(s, a)] = page;
        if (s == end[0] && a == end[1]) break;
        if (a < counts[s]) {
          a++;
        } else {
          s++;
          a = 1;
        }
      }
    }
    final ayahs = [
      for (final e in first.entries) (surah: e.key.$1, ayah: e.key.$2, page: e.value, lastPage: last[e.key]!),
    ];
    final lines = ints(json['ayah_lines'] ?? const <int>[]);
    return MushafData(
      counts: counts,
      names: ['', for (final s in surahs) s['name_ar'] as String],
      ayahs: ayahs,
      divisions: [for (final d in json['divisions'] as List) (ints((d as List).sublist(0, 2))[0], d[1] as int)],
      // One [start_line, end_line] pair per ayah, in the same order as `ayahs`.
      ayahStarts: [
        if (lines.length == ayahs.length * 2)
          for (var i = 0; i < ayahs.length; i++) (page: ayahs[i].page, line: lines[i * 2]),
      ],
      nonTextLines: [for (final l in json['page_lines'] as List) ((l as List)[0] - 1) * _linesPerPage + l[1] as int],
    );
  }

  /// `counts[surah]` is the ayah count (index 0 unused).
  final List<int> counts;
  final List<String> names;

  /// One row per ayah in mushaf order; only reviews and page measures need it.
  final List<AyahRow> ayahs;

  /// Start of each thumn, in order.
  final List<Ref> divisions;
  final List<LineStart> ayahStarts;
  final List<int> nonTextLines;
  final Map<Ref, int> _at;

  int? indexOf(Ref ref) => _at[ref];

  bool contains(Ref ref) => ref.$1 >= 1 && ref.$1 < counts.length && ref.$2 >= 1 && ref.$2 <= counts[ref.$1];

  int? pageOf(Ref ref) {
    final i = _at[ref];
    return i == null ? null : ayahs[i].page;
  }

  /// Every page a recitation from [from] to [to] (inclusive) touches; the twin of
  /// `pagesBetween` in apps/server/src/modules/mushaf/mushaf-data.ts.
  List<int> pagesBetween(Ref from, Ref to) {
    final a = _at[from];
    final b = _at[to];
    if (a == null || b == null) throw ArgumentError('Unknown ayah in range');
    if (b < a) throw ArgumentError('Invalid range: the end is before the start');
    final first = ayahs[a].page;
    final last = ayahs[b].lastPage;
    return [for (var p = first; p <= last; p++) p];
  }
}

int _byTime(RangeEvent a, RangeEvent b) {
  final time = a.recordedAt.compareTo(b.recordedAt);
  return time != 0 ? time : a.id.compareTo(b.id);
}

/// Events with corrections applied: the latest correction of an event (following
/// chains) replaces its range and grade; one pointing at nothing is ignored.
List<RangeEvent> effectiveEvents(List<RangeEvent> events) {
  final sorted = [...events]..sort(_byTime);
  final byId = {for (final e in sorted) e.id: e};
  RangeEvent? root(RangeEvent e) {
    RangeEvent? current = e;
    for (var i = 0; i < 50 && current != null; i++) {
      if (current.type != 'correction') return current;
      current = byId[current.correctsEventId];
    }
    return null;
  }

  final latest = <String, RangeEvent>{};
  for (final e in sorted) {
    if (e.type != 'correction') continue;
    final original = root(e);
    if (original != null) latest[original.id] = e;
  }
  return [
    for (final e in sorted)
      if (e.type != 'correction')
        if (latest[e.id] case final c?)
          RangeEvent(id: e.id, type: e.type, from: c.from, to: c.to, grade: c.grade, recordedAt: e.recordedAt)
        else
          e,
  ];
}

RangeEvent? _lastOf(List<RangeEvent> events, String type) => events.reversed.where((e) => e.type == type).firstOrNull;

/// The ayah after [p] in the plan's direction (ayahs always ascend).
Ref? _successor(MushafData m, Ref p, bool backward) {
  final (s, a) = p;
  if (a < (s < m.counts.length ? m.counts[s] : 0)) return (s, a + 1);
  if (!backward) return s < _surahs ? (s + 1, 1) : null;
  return s > 1 ? (s - 1, 1) : null;
}

Range? _nextNew(MushafData m, PlanRules plan, List<RangeEvent> events) {
  final n = plan.dailyNewAyahs ?? 0;
  final lines = plan.dailyNewLines ?? 0;
  final thumns = plan.dailyNewThumns ?? 0;
  if (n < 1 && thumns < 1 && lines < 1) return null;
  final last = _lastOf(events, 'new');
  if (last != null && last.grade <= _repeatUpToGrade) return (from: last.from, to: last.to);
  final from = last == null ? plan.start : _successor(m, last.to, plan.backward);
  if (from == null) return null;
  if (n < 1) return thumns >= 1 ? _newByThumns(m, plan, from, thumns) : _newByLines(m, plan, from, lines);
  var to = from;
  if (plan.backward) {
    // A range never runs from a higher surah to a lower one.
    final end = from.$2 + n - 1;
    to = (from.$1, end < m.counts[from.$1] ? end : m.counts[from.$1]);
  } else {
    for (var i = 1; i < n; i++) {
      final next = _successor(m, to, false);
      if (next == null) break;
      to = next;
    }
  }
  return (from: from, to: to);
}

Ref _pair(AyahRow row) => (row.surah, row.ayah);

Range? _newByThumns(MushafData m, PlanRules plan, Ref from, int thumns) {
  final fromAt = m.indexOf(from);
  if (fromAt == null) return null;
  final endAt = _thumnWindowEnd(m, fromAt, thumns);
  if (endAt == null) return null;
  var to = _pair(m.ayahs[endAt > fromAt ? endAt : fromAt]);
  if (plan.backward && to.$1 != from.$1) to = (from.$1, m.counts[from.$1]);
  return (from: from, to: to);
}

/// A window of [lines] text lines from the line the first ayah begins on; every
/// ayah beginning inside it is taken whole.
Range? _newByLines(MushafData m, PlanRules plan, Ref from, int lines) {
  if (m.ayahStarts.isEmpty) return null;
  final nonText = [...m.nonTextLines]..sort();
  int? ordinal(Ref ref) {
    final i = m.indexOf(ref);
    if (i == null) return null;
    final line = (m.ayahStarts[i].page - 1) * _linesPerPage + m.ayahStarts[i].line;
    var lo = 0;
    var hi = nonText.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (nonText[mid] < line) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return line - lo;
  }

  final first = ordinal(from);
  if (first == null) return null;
  final lastLine = first + lines - 1;
  var to = from;
  while (true) {
    final next = _successor(m, to, plan.backward);
    if (next == null || (plan.backward && next.$1 != to.$1)) break;
    final at = ordinal(next);
    if (at == null || at > lastLine) break;
    to = next;
  }
  return (from: from, to: to);
}

/// The memorised area as ayah indexes, or null when nothing is memorised yet.
({int startAt, int endAt})? _memorisedArea(MushafData m, PlanRules plan, List<RangeEvent> events) {
  final last = _lastOf(events, 'new');
  if (last == null) return null;
  if (!plan.backward) {
    final startAt = m.indexOf(plan.start);
    final endAt = m.indexOf(last.to);
    return startAt == null || endAt == null || endAt < startAt ? null : (startAt: startAt, endAt: endAt);
  }
  // Backward (Ahmed's rule): from the first surah after the one being learned
  // (a finished surah counts) up to the end of the start surah.
  final (surah, ayah) = last.to;
  final finished = surah < m.counts.length && ayah >= m.counts[surah];
  final first = finished ? surah : surah + 1;
  final endSurah = plan.start.$1;
  if (first > endSurah) return null;
  final startAt = m.indexOf((first, 1));
  final endAt = m.indexOf((endSurah, m.counts[endSurah]));
  if (startAt == null || endAt == null || endAt < startAt) return null;
  return (startAt: startAt, endAt: endAt < m.ayahs.length - 1 ? endAt : m.ayahs.length - 1);
}

Range? _nextMinor(MushafData m, PlanRules plan, List<RangeEvent> events) {
  final area = plan.minorReviewPages >= 1 ? _memorisedArea(m, plan, events) : null;
  if (area == null) return null;
  final rows = m.ayahs;
  final (:startAt, :endAt) = area;
  if (plan.backward) {
    final lastPage = rows[startAt].page + plan.minorReviewPages - 1;
    var toAt = startAt;
    while (toAt + 1 <= endAt && rows[toAt + 1].lastPage <= lastPage) {
      toAt++;
    }
    return (from: _pair(rows[startAt]), to: _pair(rows[toAt]));
  }
  final wanted = rows[endAt].lastPage - plan.minorReviewPages + 1;
  final firstPage = wanted > rows[startAt].page ? wanted : rows[startAt].page;
  final found = rows.indexWhere((r) => r.lastPage >= firstPage);
  return (from: _pair(rows[found > startAt ? found : startAt]), to: _pair(rows[endAt]));
}

Range? _nextMajor(MushafData m, PlanRules plan, List<RangeEvent> events) {
  final thumns = plan.majorReviewThumns ?? 0;
  final juz = plan.majorReviewJuz;
  final area = thumns > 0 || juz > 0 ? _memorisedArea(m, plan, events) : null;
  if (area == null) return null;
  final rows = m.ayahs;
  final (:startAt, :endAt) = area;
  final prior = _lastOf(events, 'major_review');
  var fromAt = startAt;
  if (prior != null) {
    final priorAt = m.indexOf(prior.to);
    if (priorAt != null && priorAt + 1 <= endAt && priorAt + 1 > startAt) fromAt = priorAt + 1;
  }
  var toAt = fromAt;
  if (thumns > 0) {
    final end = _thumnWindowEnd(m, fromAt, thumns);
    if (end == null) return null;
    toAt = end;
  } else {
    final pages = ((juz * _pagesPerJuz * 1000).round() / 1000).ceil();
    final lastPage = rows[fromAt].page + pages - 1;
    while (toAt + 1 < rows.length && rows[toAt + 1].page <= lastPage) {
      toAt++;
    }
  }
  return (from: _pair(rows[fromAt]), to: _pair(rows[toAt < endAt ? toAt : endAt]));
}

/// Last ayah index of a window of [n] thumns starting inside the thumn that holds [fromAt].
int? _thumnWindowEnd(MushafData m, int fromAt, int n) {
  final starts = [for (final d in m.divisions) m.indexOf(d)];
  if (starts.isEmpty || starts.contains(null)) return null;
  var holder = 0;
  while (holder + 1 < starts.length && starts[holder + 1]! <= fromAt) {
    holder++;
  }
  final next = holder + n < starts.length ? starts[holder + n] : null;
  return next == null ? m.ayahs.length - 1 : next - 1;
}

/// [type] is `new`, `minor_review` or `major_review`.
Range? suggestNextRange(MushafData m, PlanRules plan, List<RangeEvent> events, String type) {
  final effective = effectiveEvents(events);
  if (type == 'new') return _nextNew(m, plan, effective);
  if (m.ayahs.isEmpty) return null;
  return type == 'minor_review' ? _nextMinor(m, plan, effective) : _nextMajor(m, plan, effective);
}
