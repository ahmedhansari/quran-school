// T230 (scenario shared by test/ and integration_test/): a teacher's day without any connection. 25 recitations are recorded through the real
// halaqa screen while the network is down, then the connection returns and every one reaches
// the server exactly once. Runs on a device (`flutter test integration_test -d <device>`) and
// headless in CI (`flutter test integration_test`); the server here is the in-memory stand-in
// for `/sync/push`, the real one is exercised by `test/e2e/server_sync_test.dart`.
import 'package:quran_school_app/l10n/delegates.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/core/db/database_providers.dart';
import 'package:quran_school_app/core/sync/sync_engine.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/sync/sync_providers.dart';
import 'package:quran_school_app/features/teacher/halaqa_today_screen.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

import '../../core/sync/fake_server.dart';
import 'seed.dart';

const total = 25;

/// Records [total] recitations through the halaqa screen with the network down, then syncs.
Future<void> runOfflineDay(WidgetTester tester) async {
  final db = memoryDb();
  addTearDown(db.close);
  await seed(db);
  // Grow the seeded halaqa (2 students) to 25.
  for (var i = 3; i <= total; i++) {
    await db
        .into(db.students)
        .insert(
          StudentsCompanion.insert(
            id: 's-$i',
            globalStudentId: 'g-s-$i',
            fullName: 'طالب $i',
            gender: 'm',
            status: 'active',
          ),
        );
    await db
        .into(db.enrollments)
        .insert(
          EnrollmentsCompanion.insert(
            id: 'e-s-$i',
            studentId: 's-$i',
            halaqaId: 'h-1',
            fromDate: '2026-01-01',
          ),
        );
    await db
        .into(db.plans)
        .insert(
          PlansCompanion.insert(
            studentId: 's-$i',
            direction: 'forward',
            startSurah: 2,
            startAyah: 1,
            dailyNewAyahs: const Value(5),
          ),
        );
  }
  // سالم (s-2) has no plan in the seed: give him one so every student takes the default path.
  await db
      .into(db.plans)
      .insert(
        PlansCompanion.insert(
          studentId: 's-2',
          direction: 'forward',
          startSurah: 2,
          startAyah: 1,
          dailyNewAyahs: const Value(5),
        ),
      );

  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        localDatabaseProvider.overrideWith((ref) => db),
        syncNowProvider.overrideWithValue(null),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 23, 6)),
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

  // Offline: the default path (open student, tap a grade) for every student.
  final server = FakeServer()..failBefore = (_) => true;
  final engine = SyncEngine(
    db: db,
    api: server,
    schoolId: 'school-1',
    appVersion: '1.0.0',
  );
  for (var i = 1; i <= total; i++) {
    final name = i == 1
        ? 'أحمد'
        : i == 2
        ? 'سالم'
        : 'طالب $i';
    final list = find.byType(Scrollable).first;
    await tester.fling(list, const Offset(0, 5000), 5000); // back to the top
    await tester.pumpAndSettle();
    final row = find.text(name);
    await tester.scrollUntilVisible(row, 120, scrollable: list);
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('grade-4')));
    await tester.pumpAndSettle();
    // Let the "saved" snackbar leave, it would cover the next rows.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }
  expect(await db.pendingCount(), total);
  expect((await engine.sync()).error, SyncError.offline);
  expect(server.stored, isEmpty);
  expect(
    await db.pendingCount(),
    total,
    reason: 'nothing is lost while offline',
  );

  // Back online.
  server.failBefore = null;
  final report = await engine.sync();
  expect(report.error, isNull);
  expect((report.sent, report.rejected), (total, 0));
  expect(server.stored, hasLength(total));
  expect(await db.pendingCount(), 0);

  // A repeat sync sends nothing new.
  expect((await engine.sync()).sent, 0);
  expect(server.stored, hasLength(total));
}
