import 'dart:io';

const quranData = '../../packages/quran-data';

List<List<String>> _csv(String path) => File(path)
    .readAsLinesSync()
    .skip(1)
    .where((l) => l.trim().isNotEmpty)
    .map((l) => l.split(',').map((v) => v.trim()).toList())
    .toList();

/// The same JSON the server's `/mushaf/editions/:code/bundle` returns, built from the data files.
Map<String, Object?> bundleOf(String code) {
  List<List<String>> file(String name) => _csv('$quranData/$code/$name.csv');
  final names = _csv('$quranData/surah_names.csv');
  int n(String v) => int.parse(v);
  return {
    'edition': {'code': code},
    'surahs': [
      for (final r in file('surahs')) {'number': n(r[0]), 'name_ar': names[n(r[0]) - 1][1], 'ayah_count': n(r[1])},
    ],
    'pages': [
      for (final r in file('pages')) {'page': n(r[0]), 'first': [n(r[1]), n(r[2])], 'last': [n(r[3]), n(r[4])]},
    ],
    'ayah_lines': [
      for (final r in file('ayah_lines')) ...[n(r[3]), n(r[5])],
    ],
    'page_lines': [
      for (final r in file('page_lines')) [n(r[0]), n(r[1]), r[2]],
    ],
    'divisions': [
      for (final r in file('divisions')) [n(r[1]), n(r[2]), n(r[3]), n(r[4])],
    ],
  };
}
