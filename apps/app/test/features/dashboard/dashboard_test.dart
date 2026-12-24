import 'package:quran_school_app/l10n/delegates.dart';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/core/db/database_providers.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/dashboard/dashboard_screen.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

const _dashboard = {
  'generated_at': '2026-12-23T02:00:00Z', 'attendance_rate': 0.9, 'new_pages': 12.5, 'solid_pages': 40, 'review_success_rate': null,
  'struggling': [{'student_id': 's1', 'name': 'سالم', 'halaqa_name': 'حلقة الفجر', 'reasons': ['absence']}],
  'halaqat': [{'id': 'h1', 'name': 'حلقة الفجر', 'attendance_rate': 0.9, 'new_pages': 12.5, 'solid_pages': 40}],
  'curve': <Object?>[],
};
const _report = {
  'school_name': 'مدرسة النور', 'student_name': 'سالم', 'halaqa_name': 'حلقة الفجر', 'from': '2026-11-24', 'to': '2026-12-23',
  'total_pages': 3.5, 'solid_pages': 1, 'attendance': {'present': 10, 'absent': 2, 'late': 1, 'excused': 0},
  'recitations': [{'date': '2026-12-20', 'type': 'new', 'from_surah_name': 'الفاتحة', 'from_ayah': 1, 'to_surah_name': 'الفاتحة', 'to_ayah': 7, 'grade': 5}],
};

void main() {
  late AppDatabase db;
  var offline = false;
  late List<String> calls;
  final printed = <Uint8List>[];

  setUp(() {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    offline = false;
    calls = [];
    printed.clear();
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        calls.add('${options.path} ${options.queryParameters['range'] ?? ''}'.trim());
        if (offline) return handler.reject(DioException.connectionError(requestOptions: options, reason: 'off'));
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: options.path.endsWith('/report') ? _report : _dashboard));
      }));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(dio),
        localDatabaseProvider.overrideWith((ref) => db),
        printPdfProvider.overrideWithValue((bytes, name) async => printed.add(bytes)),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: const DashboardScreen(schoolId: 'sc'),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the five indicators and the struggling students with the reason', (tester) async {
    await open(tester);
    for (final value in ['40', '12.5', '90%', '—', '1']) {
      expect(find.text(value), findsOneWidget, reason: value);
    }
    expect(find.text('حلقة الفجر · غياب متكرر'), findsOneWidget);
    await tester.tap(find.text('30 يوماً'));
    await tester.pumpAndSettle();
    expect(calls, contains('/schools/sc/dashboard 30d'));
  });

  testWidgets('without a connection shows the last numbers with their date', (tester) async {
    await open(tester);
    offline = true;
    await open(tester);
    expect(find.textContaining('أرقام محفوظة'), findsOneWidget);
    expect(find.text('90%'), findsOneWidget);
  });

  testWidgets('prints an Arabic PDF report of a student', (tester) async {
    await open(tester);
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('report-s1')));
      for (var i = 0; i < 50 && printed.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await tester.pump();
      }
    });
    expect(calls, contains('/students/s1/report'));
    expect(String.fromCharCodes(printed.single.take(5)), '%PDF-');
    final out = Platform.environment['REPORT_PDF_OUT'];
    if (out != null) File(out).writeAsBytesSync(printed.single);
  });
}
