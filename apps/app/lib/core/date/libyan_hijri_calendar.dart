import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Represents an officially announced start of a Hijri month in Libya.
class HijriMonthStart {
  HijriMonthStart({
    required this.year,
    required this.month,
    required DateTime gregorianStart,
  }) : gregorianStart = DateTime.utc(
         gregorianStart.year,
         gregorianStart.month,
         gregorianStart.day,
       );

  final int year;
  final int month;
  final DateTime gregorianStart;
}

/// Resolved Hijri date with whether it came from an official announcement.
class LibyanHijriDate {
  const LibyanHijriDate({
    required this.year,
    required this.month,
    required this.day,
    required this.isOfficial,
  });

  final int year;
  final int month;
  final int day;
  final bool isOfficial;

  String get monthNameAr {
    const names = [
      'محرم',
      'صفر',
      'ربيع الأول',
      'ربيع الآخر',
      'جمادى الأولى',
      'جمادى الآخرة',
      'رجب',
      'شعبان',
      'رمضان',
      'شوال',
      'ذو القعدة',
      'ذو الحجة',
    ];
    return names[(month - 1).clamp(0, 11)];
  }
}

/// Offline Hijri/Gregorian converter using Libyan `hijri_month_starts`
/// with a tabular Islamic approximation fallback for unannounced months.
class LibyanHijriCalendar {
  LibyanHijriCalendar(List<HijriMonthStart> monthStarts)
    : _monthStarts = List<HijriMonthStart>.from(monthStarts)
        ..sort((a, b) => a.gregorianStart.compareTo(b.gregorianStart));

  final List<HijriMonthStart> _monthStarts;

  LibyanHijriDate fromGregorian(DateTime date) {
    final target = DateTime.utc(date.year, date.month, date.day);

    for (var i = 0; i < _monthStarts.length; i++) {
      final current = _monthStarts[i];
      if (target.isBefore(current.gregorianStart)) {
        continue;
      }
      final diffDays = target.difference(current.gregorianStart).inDays;
      final hasNext = i + 1 < _monthStarts.length;
      final inCurrentMonth = hasNext
          ? target.isBefore(_monthStarts[i + 1].gregorianStart)
          : diffDays < 30;

      if (inCurrentMonth && diffDays >= 0 && diffDays < 30) {
        return LibyanHijriDate(
          year: current.year,
          month: current.month,
          day: diffDays + 1,
          isOfficial: true,
        );
      }
    }

    return _approximateHijri(target);
  }

  LibyanHijriDate _approximateHijri(DateTime utcDate) {
    final jd = _gregorianToJulianDay(utcDate.year, utcDate.month, utcDate.day);
    var l = jd - 1948440 + 10632;
    final n = ((l - 1) / 10631).floor();
    l = l - 10631 * n + 354;
    final j =
        ((10985 - l) / 5316).floor() * ((50 * l) / 17719).floor() +
        (l / 5670).floor() * ((43 * l) / 15238).floor();
    l =
        l -
        ((30 - j) / 15).floor() * ((17719 * j) / 50).floor() -
        (j / 16).floor() * ((15238 * j) / 43).floor() +
        29;
    final month = ((24 * l) / 709).floor();
    final day = l - ((709 * month) / 24).floor();
    final year = 30 * n + j - 30;

    return LibyanHijriDate(
      year: year,
      month: month,
      day: day,
      isOfficial: false,
    );
  }

  int _gregorianToJulianDay(int year, int month, int day) {
    final a = ((14 - month) / 12).floor();
    final y = year + 4800 - a;
    final m = month + 12 * a - 3;
    return day +
        ((153 * m + 2) / 5).floor() +
        365 * y +
        (y / 4).floor() -
        (y / 100).floor() +
        (y / 400).floor() -
        32045;
  }
}

class HijriMonthStartsNotifier extends Notifier<List<HijriMonthStart>> {
  HijriMonthStartsNotifier([this._initial = const []]);

  final List<HijriMonthStart> _initial;

  @override
  List<HijriMonthStart> build() => List<HijriMonthStart>.from(_initial);

  void upsert(HijriMonthStart entry) {
    final updated = state
        .where((e) => !(e.year == entry.year && e.month == entry.month))
        .toList();
    updated.add(entry);
    updated.sort((a, b) => a.gregorianStart.compareTo(b.gregorianStart));
    state = updated;
  }
}

final hijriMonthStartsProvider =
    NotifierProvider<HijriMonthStartsNotifier, List<HijriMonthStart>>(
      HijriMonthStartsNotifier.new,
    );
