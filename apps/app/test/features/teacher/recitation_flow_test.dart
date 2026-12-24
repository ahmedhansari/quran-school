import 'package:quran_school_app/l10n/delegates.dart';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/core/db/database_providers.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/sync/sync_providers.dart';
import 'package:quran_school_app/features/teacher/halaqa_today_screen.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

import 'seed.dart';

void main() {
  late AppDatabase db;
  var now = DateTime(2026, 12, 23, 6);

  Future<void> open(WidgetTester tester, {Dio? api}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localDatabaseProvider.overrideWith((ref) => db),
          syncNowProvider.overrideWithValue(null),
          clockProvider.overrideWithValue(() => now),
          if (api != null) apiClientProvider.overrideWithValue(api),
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
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<List<Map<String, Object?>>> queued() async => [
    for (final row in await db.select(db.outbox).get())
      ((jsonDecode(row.payload) as Map)['data'] as Map).cast<String, Object?>(),
  ];

  setUp(() async {
    now = DateTime(2026, 12, 23, 6);
    db = memoryDb();
    await seed(db);
  });
  tearDown(() => db.close());

  testWidgets('lists the halaqa with today\'s suggested range', (tester) async {
    await open(tester);
    expect(find.text('حلقة الفجر'), findsOneWidget);
    expect(find.text('المقترح: البقرة 1–5'), findsOneWidget);
    expect(find.text('لا توجد خطة'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('أحمد'))),
      TextDirection.rtl,
    );
  });

  testWidgets('T228: the default path records a recitation in at most 3 taps', (
    tester,
  ) async {
    await open(tester);
    var taps = 0;
    await tap(tester, find.text('أحمد'));
    taps++;
    await tap(tester, find.byKey(const Key('grade-4')));
    taps++;
    expect(taps, lessThanOrEqualTo(3));
    final saved = (await queued()).single;
    expect(saved, containsPair('student_id', 's-1'));
    expect(saved, containsPair('type', 'new'));
    expect(saved, containsPair('grade', 4));
    expect(saved, containsPair('mushaf_edition_id', 'ed-1'));
    expect(
      [
        saved['from_surah'],
        saved['from_ayah'],
        saved['to_surah'],
        saved['to_ayah'],
      ],
      [2, 1, 2, 5],
    );
    expect(
      find.byKey(const Key('grade-4')),
      findsNothing,
      reason: 'the sheet closed',
    );
    expect(find.textContaining('حُفظ تسميع أحمد'), findsOneWidget);
    expect(find.text('سُمّع: البقرة 1–5 · التقدير 4'), findsOneWidget);
  });

  testWidgets('error tags go with the grade', (tester) async {
    await open(tester);
    await tap(tester, find.text('أحمد'));
    await tap(tester, find.text('تجويد'));
    await tap(tester, find.byKey(const Key('grade-3')));
    expect((await queued()).single['error_tags'], ['tajweed']);
  });

  testWidgets(
    'a low grade repeats the same range the next day; a good one moves on',
    (tester) async {
      await open(tester);
      await tap(tester, find.text('أحمد'));
      await tap(tester, find.byKey(const Key('grade-2')));
      now = DateTime(2026, 12, 24, 6);
      await open(tester);
      await tester.pumpWidget(const SizedBox());
      await open(tester);
      expect(find.text('المقترح: البقرة 1–5'), findsOneWidget);
    },
  );

  testWidgets('a mistake is fixed by a correction event; the original stays', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, find.text('أحمد'));
    await tap(tester, find.byKey(const Key('grade-2')));
    await tap(tester, find.text('أحمد'));
    await tap(tester, find.byKey(const Key('edit-today')));
    await tap(tester, find.byKey(const Key('grade-5')));
    final events = await queued();
    expect(events, hasLength(2));
    expect(events.last, containsPair('type', 'correction'));
    expect(events.last['corrects_event_id'], events.first['id']);
    expect(events.last, containsPair('grade', 5));
    expect(await db.select(db.recitationEvents).get(), hasLength(2));
    expect(find.text('سُمّع: البقرة 1–5 · التقدير 5'), findsOneWidget);
  });

  testWidgets('without a plan the teacher picks the range before grading', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, find.text('سالم'));
    expect(
      tester.widget<OutlinedButton>(find.byKey(const Key('grade-4'))).onPressed,
      isNull,
    );
    await tap(tester, find.text('حدد النطاق'));
    await tester.enterText(find.byKey(const Key('from-ayah')), '1');
    await tester.enterText(find.byKey(const Key('to-ayah')), '999');
    await tap(tester, find.text('تأكيد'));
    expect(find.text('النطاق غير صحيح'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('to-ayah')), '7');
    await tap(tester, find.text('تأكيد'));
    await tap(tester, find.byKey(const Key('grade-4')));
    final saved = (await queued()).single;
    expect(
      [
        saved['from_surah'],
        saved['from_ayah'],
        saved['to_surah'],
        saved['to_ayah'],
      ],
      [1, 1, 1, 7],
    );
  });

  testWidgets('the plan is saved on the server and the suggestion follows it', (
    tester,
  ) async {
    final sent = <(String, Object?)>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            sent.add(('${options.method} ${options.path}', options.data));
            handler.resolve(Response(requestOptions: options, statusCode: 200));
          },
        ),
      );
    await open(tester, api: dio);
    await tap(tester, find.text('سالم'));
    await tap(tester, find.text('خطة الحفظ'));
    await tester.enterText(find.byKey(const Key('plan-amount')), '7');
    await tap(tester, find.text('حفظ'));
    expect(sent.single.$1, 'PUT /students/s-2/plan');
    expect(sent.single.$2, containsPair('daily_new_ayahs', 7));
    expect(sent.single.$2, containsPair('direction', 'forward'));
    expect(find.text('المقترح: الفاتحة 1–7'), findsOneWidget);
  });

  testWidgets('the major review is set in hizbs, from half a hizb', (
    tester,
  ) async {
    final sent = <Map<String, Object?>>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            sent.add((options.data as Map).cast());
            handler.resolve(Response(requestOptions: options, statusCode: 200));
          },
        ),
      );
    await open(tester, api: dio);
    await tap(tester, find.text('أحمد'));
    await tap(tester, find.text('خطة الحفظ'));
    // The seeded plan holds one juz, shown as two hizbs.
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('plan-major')))
          .controller!
          .text,
      '2',
    );
    for (final bad in ['0.25', '1.2', '61']) {
      await tester.enterText(find.byKey(const Key('plan-major')), bad);
      await tap(tester, find.text('حفظ'));
      expect(
        find.text('من نصف حزب فأكثر، أو 0 لإيقافها'),
        findsOneWidget,
        reason: bad,
      );
    }
    expect(sent, isEmpty);
    await tester.enterText(find.byKey(const Key('plan-major')), '0.5');
    await tap(tester, find.text('حفظ'));
    expect(sent.single, containsPair('major_review_thumns', 4));
    expect(sent.single, containsPair('major_review_juz', 0));
  });
}
