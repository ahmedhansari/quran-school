import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/progress/next_range.dart';

import 'mushaf_fixture.dart';

void main() {
  final m = MushafData.fromBundle(bundleOf('qalun-libya'));

  test('T053: a range inside one page touches that page only', () {
    final page = m.pageOf((1, 1))!;
    expect(m.pagesBetween((1, 1), (1, 1)), [page]);
  });

  test('T053: a range counts every page from the first ayah to the end of the last', () {
    final end = m.counts[2];
    final pages = m.pagesBetween((2, 1), (2, end));
    expect(pages.first, m.pageOf((2, 1)));
    expect(pages.last, m.ayahs.firstWhere((a) => a.surah == 2 && a.ayah == end).lastPage);
    for (var i = 1; i < pages.length; i++) {
      expect(pages[i], pages[i - 1] + 1);
    }
  });

  test('T053: an end before the start, or an unknown ayah, is refused', () {
    expect(() => m.pagesBetween((2, 5), (2, 1)), throwsArgumentError);
    expect(() => m.pagesBetween((1, 1), (1, 99)), throwsArgumentError);
  });
}
