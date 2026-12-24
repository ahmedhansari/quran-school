import 'package:quran_school_app/l10n/delegates.dart';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/core/db/database_providers.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/sync/sync_providers.dart';
import 'package:quran_school_app/features/teacher/attendance_repository.dart';
import 'package:quran_school_app/features/teacher/halaqa_today_screen.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

import 'seed.dart';

void main() {
  test('the session is picked from the weekday and the nearest start time', () {
    // 2026-12-23 is a Wednesday: ISO day 3.
    const schedule =
        '[{"day":3,"slot":1,"start_time":"07:00"},{"day":3,"slot":2,"start_time":"16:00"},{"day":4,"slot":2,"start_time":"07:00"}]';
    expect(currentSlot(schedule, DateTime(2026, 12, 23, 8)), 1);
    expect(currentSlot(schedule, DateTime(2026, 12, 23, 14)), 2);
    expect(currentSlot(schedule, DateTime(2026, 12, 24, 16)), 2);
    expect(
      currentSlot(schedule, DateTime(2026, 12, 25, 16)),
      1,
      reason: 'no session that day',
    );
    expect(currentSlot('[]', DateTime(2026, 12, 23, 16)), 1);
    expect(
      currentSlot('[{"day":3}, 5]', DateTime(2026, 12, 23, 16)),
      1,
      reason: 'unreadable entries are ignored',
    );
  });

  group('screen', () {
    late AppDatabase db;
    var now = DateTime(2026, 12, 23, 6);

    Future<void> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localDatabaseProvider.overrideWith((ref) => db),
            syncNowProvider.overrideWithValue(null),
            clockProvider.overrideWithValue(() => now),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: const HalaqaTodayScreen(halaqaId: 'h-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-attendance')));
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder statusOf(String id, String label) => find.descendant(
      of: find.byKey(Key('attendance-$id')),
      matching: find.text(label),
    );

    Future<List<Map<String, Object?>>> queued() async => [
      for (final row in await db.select(db.outbox).get())
        ((jsonDecode(row.payload) as Map)['data'] as Map)
            .cast<String, Object?>(),
    ];

    setUp(() async {
      now = DateTime(2026, 12, 23, 6);
      db = memoryDb();
      await seed(db);
    });
    tearDown(() => db.close());

    testWidgets('everyone is present until tapped; a tap cycles the status', (
      tester,
    ) async {
      await open(tester);
      expect(statusOf('s-1', 'حاضر'), findsOneWidget);
      expect(statusOf('s-2', 'حاضر'), findsOneWidget);
      for (final label in ['غائب', 'متأخر', 'مستأذن', 'حاضر']) {
        await tap(tester, find.text('أحمد'));
        expect(statusOf('s-1', label), findsOneWidget);
      }
      expect(
        await queued(),
        isEmpty,
        reason: 'nothing is recorded before saving',
      );
    });

    testWidgets('25 students with 3 absent take 4 taps', (tester) async {
      for (var i = 3; i <= 25; i++) {
        await db
            .into(db.students)
            .insert(
              StudentsCompanion.insert(
                id: 's-$i',
                globalStudentId: 'g-$i',
                fullName: 'طالب $i',
                gender: 'm',
                status: 'active',
              ),
            );
        await db
            .into(db.enrollments)
            .insert(
              EnrollmentsCompanion.insert(
                id: 'e-$i',
                studentId: 's-$i',
                halaqaId: 'h-1',
                fromDate: '2026-01-01',
              ),
            );
      }
      await open(tester);
      for (final name in ['أحمد', 'سالم', 'طالب 3']) {
        await tap(tester, find.text(name));
      }
      expect(
        find.text('حاضر 22 · غائب 3 · متأخر 0 · مستأذن 0'),
        findsOneWidget,
      );
      await tap(tester, find.byKey(const Key('save-attendance')));
      final events = await queued();
      expect(events, hasLength(25));
      expect(
        events
            .where((e) => e['status'] == 'absent')
            .map((e) => e['student_id'])
            .toSet(),
        {'s-1', 's-2', 's-3'},
      );
      expect(events.first, containsPair('session_date', '2026-12-23'));
      expect(events.first, containsPair('session_slot', 1));
      expect(find.text('حُفظ الحضور.'), findsOneWidget);
    });

    testWidgets('saving again only records what changed; the old events stay', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, find.text('أحمد'));
      await tap(tester, find.byKey(const Key('save-attendance')));
      expect(
        find.text('غائب'),
        findsOneWidget,
        reason: 'back on the halaqa list',
      );

      now = DateTime(2026, 12, 23, 7);
      await open(tester);
      expect(statusOf('s-1', 'غائب'), findsOneWidget);
      await tap(tester, find.byKey(const Key('all-present')));
      expect(statusOf('s-1', 'حاضر'), findsOneWidget);
      await tap(tester, find.byKey(const Key('save-attendance')));
      final events = await queued();
      expect(events, hasLength(3));
      expect(events.last, containsPair('student_id', 's-1'));
      expect(events.last, containsPair('status', 'present'));
      expect(await db.select(db.attendanceEvents).get(), hasLength(3));
    });

    testWidgets('the second session of the day is separate', (tester) async {
      await (db.update(db.halaqat)).write(
        const HalaqatCompanion(
          schedule: Value(
            '[{"day":3,"slot":1,"start_time":"07:00"},{"day":3,"slot":2,"start_time":"16:00"}]',
          ),
        ),
      );
      await open(tester);
      await tap(tester, find.text('أحمد'));
      await tap(tester, find.byKey(const Key('save-attendance')));

      now = DateTime(2026, 12, 23, 16);
      await open(tester);
      expect(
        statusOf('s-1', 'حاضر'),
        findsOneWidget,
        reason: 'picked session 2 on its own',
      );
      await tap(tester, find.text('الأولى'));
      expect(statusOf('s-1', 'غائب'), findsOneWidget);
      await tap(tester, find.text('الثانية'));
      await tap(tester, find.byKey(const Key('save-attendance')));
      expect((await queued()).map((e) => e['session_slot']).toSet(), {1, 2});
    });
  });
}
