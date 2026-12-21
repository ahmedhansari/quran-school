import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quran_school_app/core/date/libyan_hijri_calendar.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

/// Shared widget displaying both Libyan Hijri and Gregorian dates.
class HijriGregorianDateText extends ConsumerWidget {
  const HijriGregorianDateText({
    required this.date,
    super.key,
  });

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final monthStarts = ref.watch(hijriMonthStartsProvider);
    final hijri = LibyanHijriCalendar(monthStarts).fromGregorian(date);

    final gregorianIso =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';

    final statusLabel = hijri.isOfficial
        ? l10n.hijriOfficialLabel
        : l10n.hijriApproximateLabel;

    final hijriFormatted =
        '${hijri.day} ${hijri.monthNameAr} ${hijri.year} ($statusLabel)';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${l10n.hijriDateLabel}: $hijriFormatted'),
        Text('${l10n.gregorianDateLabel}: $gregorianIso'),
      ],
    );
  }
}
