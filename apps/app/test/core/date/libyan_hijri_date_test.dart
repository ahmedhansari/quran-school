import 'package:quran_school_app/l10n/delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/date/hijri_gregorian_date_text.dart';
import 'package:quran_school_app/core/date/libyan_hijri_calendar.dart';
import 'package:quran_school_app/features/platform_admin/hijri_month_starts_admin_screen.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

void main() {
  group('LibyanHijriCalendar', () {
    test('resolves announced month from hijri_month_starts as official', () {
      final calendar = LibyanHijriCalendar([
        HijriMonthStart(
          year: 1448,
          month: 1,
          gregorianStart: DateTime(2026, 6, 16),
        ),
        HijriMonthStart(
          year: 1448,
          month: 2,
          gregorianStart: DateTime(2026, 7, 16),
        ),
      ]);

      final day1 = calendar.fromGregorian(DateTime(2026, 6, 16));
      expect(day1.year, 1448);
      expect(day1.month, 1);
      expect(day1.day, 1);
      expect(day1.isOfficial, isTrue);

      final day5 = calendar.fromGregorian(DateTime(2026, 6, 20));
      expect(day5.year, 1448);
      expect(day5.month, 1);
      expect(day5.day, 5);
      expect(day5.isOfficial, isTrue);
    });

    test('falls back to approximate calculation for unannounced month', () {
      final calendar = LibyanHijriCalendar(const []);

      final approx = calendar.fromGregorian(DateTime(2026, 8, 15));
      expect(approx.isOfficial, isFalse);
      expect(approx.year, 1448);
      expect(approx.month, inInclusiveRange(1, 12));
      expect(approx.day, inInclusiveRange(1, 30));
    });

    test('correcting month start shifts Hijri date by one day automatically', () {
      final before = LibyanHijriCalendar([
        HijriMonthStart(
          year: 1448,
          month: 1,
          gregorianStart: DateTime(2026, 6, 16),
        ),
      ]);
      expect(before.fromGregorian(DateTime(2026, 6, 17)).day, 2);

      final afterCorrection = LibyanHijriCalendar([
        HijriMonthStart(
          year: 1448,
          month: 1,
          gregorianStart: DateTime(2026, 6, 17),
        ),
      ]);
      final corrected = afterCorrection.fromGregorian(DateTime(2026, 6, 17));
      expect(corrected.year, 1448);
      expect(corrected.month, 1);
      expect(corrected.day, 1);
      expect(corrected.isOfficial, isTrue);
    });
  });

  group('Hijri widgets', () {
    testWidgets('HijriGregorianDateText renders both Hijri and Gregorian dates', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            hijriMonthStartsProvider.overrideWith(
              () => HijriMonthStartsNotifier([
                HijriMonthStart(
                  year: 1448,
                  month: 1,
                  gregorianStart: DateTime(2026, 6, 16),
                ),
              ]),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: Scaffold(
              body: HijriGregorianDateText(
                date: DateTime(2026, 6, 16),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('2026-06-16'), findsOneWidget);
      expect(find.textContaining('1448'), findsOneWidget);
    });

    testWidgets('HijriMonthStartsAdminScreen adds a new month start entry', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            locale: Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: HijriMonthStartsAdminScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('hijri_year_field')),
        '1448',
      );
      await tester.enterText(
        find.byKey(const Key('hijri_month_field')),
        '3',
      );
      await tester.enterText(
        find.byKey(const Key('gregorian_start_field')),
        '2026-08-14',
      );

      await tester.tap(find.byKey(const Key('save_month_start_button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('1448/03'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.textContaining('2026-08-14'),
        ),
        findsOneWidget,
      );
    });
  });
}
