import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/progress/next_range.dart';

import 'mushaf_fixture.dart';

void main() {
  final doc = jsonDecode(File('$quranData/test-cases/next-range.json').readAsStringSync()) as Map<String, Object?>;
  final editions = (doc['editions'] as Map).cast<String, Map<String, Object?>>();
  final cases = (doc['cases'] as List).cast<Map<String, Object?>>();

  MushafData mushaf(String code) {
    final def = editions[code]!;
    if (def['data'] != null) return MushafData.fromBundle(bundleOf(def['data'] as String));
    return MushafData(counts: [0, ...(def['surah_counts'] as List).cast<int>()]);
  }

  Ref ref(Object? pair) => ((pair as List)[0] as int, pair[1] as int);

  test('reads every shared case (T220)', () => expect(cases.length, greaterThanOrEqualTo(30)));

  for (final c in cases) {
    test(c['name'] as String, () {
      final p = c['plan'] as Map<String, Object?>;
      final plan = PlanRules(
        backward: p['direction'] == 'backward',
        start: ref(p['start']),
        dailyNewAyahs: p['daily_new_ayahs'] as int?,
        dailyNewLines: p['daily_new_lines'] as int?,
        dailyNewThumns: p['daily_new_thumns'] as int?,
        minorReviewPages: p['minor_review_pages'] as int,
        majorReviewJuz: (p['major_review_juz'] as num).toDouble(),
        majorReviewThumns: p['major_review_thumns'] as int?,
      );
      final events = [
        for (final e in (c['events'] as List).cast<Map<String, Object?>>())
          RangeEvent(
            id: e['id'] as String,
            type: e['type'] as String,
            from: ref(e['from']),
            to: ref(e['to']),
            grade: e['grade'] as int,
            recordedAt: e['recorded_at'] as String,
            correctsEventId: e['corrects_event_id'] as String?,
          ),
      ];
      final expected = c['expect'] as Map<String, Object?>?;
      final got = suggestNextRange(mushaf(c['edition'] as String), plan, events, c['type'] as String);
      expect(got, expected == null ? isNull : (from: ref(expected['from']), to: ref(expected['to'])));
    });
  }
}
