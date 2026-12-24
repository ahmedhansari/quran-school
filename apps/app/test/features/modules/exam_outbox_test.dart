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
import 'package:quran_school_app/features/modules/exam_outbox.dart';
import 'package:quran_school_app/features/modules/exams_screens.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';
import 'package:quran_school_app/l10n/delegates.dart';

/// An exam result entered without a connection waits on the device, in the encrypted database, and goes once, with the same id.
void main() {
  late AppDatabase db;
  var online = false;
  late List<Map<Object?, Object?>> posted;

  setUp(() {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    online = false;
    posted = [];
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
        if (o.path == '/exams/assignments') {
          return h.resolve(Response(requestOptions: o, data: {
            'items': [
              {'id': 'a1', 'student_id': 's1', 'student_name': 'أحمد', 'unit_juz': 1, 'status': 'assigned'}
            ]
          }));
        }
        if (!online) return h.reject(DioException.connectionError(requestOptions: o, reason: 'offline'));
        posted.add((o.data as Map).cast<Object?, Object?>());
        h.resolve(Response(requestOptions: o, data: {'id': 'x', 'status': 'accepted'}));
      }));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(dio),
        apiConfigProvider.overrideWithValue(ApiConfig(baseUrl: 'http://test', appVersion: '1.0.0', deviceIdProvider: () async => 'dev-test')),
        localDatabaseProvider.overrideWith((ref) async => db),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: const MyExamsScreen(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('offline: the result is kept on the device, then sent once with the same id', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('record_s1')));
    await tester.pumpAndSettle();
    for (final (k, v) in [('score', '85'), ('from_surah', '78'), ('from_ayah', '1'), ('to_surah', '114'), ('to_ayah', '6')]) {
      await tester.enterText(find.byKey(Key('field_$k')), v);
    }
    await tester.tap(find.byKey(const Key('form_save')));
    await tester.pumpAndSettle();
    expect(posted, isEmpty);
    expect(find.text('حُفظت النتيجة على الجهاز وستُرسل عند عودة الاتصال'), findsOneWidget);
    expect(await ExamOutbox(db).count(), 1);
    expect(find.byKey(const Key('exams_sync')), findsOneWidget);

    online = true;
    await tester.tap(find.byKey(const Key('exams_sync')));
    await tester.pumpAndSettle();
    expect(posted, hasLength(1));
    expect(posted.single['score'], 85);
    expect(await ExamOutbox(db).count(), 0);

    // The same id again is what the server ignores, so a double send cannot double the result.
    final id = posted.single['id'];
    expect(id, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-7')));
  });

  test('flush: a refused result stays and does not hold up the ones after it', () async {
    final box = ExamOutbox(db);
    await box.enqueue({'id': 'bad', 'score': 1});
    await box.enqueue({'id': 'good', 'score': 2});
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
        final id = (o.data as Map)['id'];
        if (id == 'bad') {
          return h.reject(DioException.badResponse(statusCode: 422, requestOptions: o, response: Response(requestOptions: o, statusCode: 422)));
        }
        h.resolve(Response(requestOptions: o, data: {'status': 'accepted'}));
      }));
    final left = await box.flush(dio);
    expect(left, 1);
    expect((await box.pending()).single['id'], 'bad');
  });
}
