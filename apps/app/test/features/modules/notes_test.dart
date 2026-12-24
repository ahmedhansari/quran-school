import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/flags/feature_flags.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/modules/notes_screen.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';
import 'package:quran_school_app/l10n/delegates.dart';

void main() {
  testWidgets('the notes entry shows only where the school switched notes on', (tester) async {
    Future<void> pump(Set<String> on) async {
      await tester.pumpWidget(ProviderScope(
        key: UniqueKey(),
        overrides: [enabledFeaturesProvider('sch1').overrideWith((ref) async => on)],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: const Scaffold(body: NotesAction(schoolId: 'sch1', studentId: 's1', name: 'أحمد')),
        ),
      ));
      await tester.pumpAndSettle();
    }

    await pump({});
    expect(find.byKey(const Key('open_student_notes')), findsNothing);
    await pump({'notes'});
    expect(find.byKey(const Key('open_student_notes')), findsOneWidget);
  });

  late Map<String, Object?> bodies;
  late List<String> calls;

  Future<void> open(WidgetTester tester, Widget home) async {
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
        calls.add('${o.method} ${o.path}');
        bodies['${o.method} ${o.path}'] = o.data;
        final items = [
          {'id': 'n1', 'student_id': 's1', 'kind': 'text', 'body': 'يحتاج مراجعة سورة النبأ', 'recorded_at': '2026-12-20T09:00:00Z'},
          {'id': 'n2', 'student_id': 's1', 'kind': 'audio', 'body': null, 'recorded_at': '2026-12-21T09:00:00Z', 'audio_seconds': 30, 'audio_available': false},
        ];
        h.resolve(Response(requestOptions: o, data: o.method == 'GET' ? {'items': items} : {'status': 'accepted'}));
      }));
    await tester.pumpWidget(ProviderScope(
      overrides: [apiClientProvider.overrideWithValue(dio)],
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: home,
      ),
    ));
    await tester.pumpAndSettle();
  }

  setUp(() {
    bodies = {};
    calls = [];
  });

  testWidgets('a teacher reads the notes of a student and adds a text note with an id made on the device', (tester) async {
    await open(tester, const NotesScreen(studentId: 's1', name: 'أحمد', canWrite: true));
    expect(calls, contains('GET /notes'));
    expect(find.text('يحتاج مراجعة سورة النبأ'), findsOneWidget);
    expect(find.text('حُذف التسجيل بعد مدة الحفظ'), findsOneWidget);
    await tester.tap(find.byKey(const Key('note_add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('field_body')), 'ممتاز اليوم');
    await tester.tap(find.byKey(const Key('form_save')));
    await tester.pumpAndSettle();
    final body = bodies['POST /notes'] as Map;
    expect(body['student_id'], 's1');
    expect(body['body'], 'ممتاز اليوم');
    expect(body['id'], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect(DateTime.parse(body['recorded_at'] as String).isUtc, isTrue);
  });

  testWidgets('a guardian only reads, from the guardian route', (tester) async {
    await open(tester, const NotesScreen(studentId: 's1', name: 'أحمد', canWrite: false, guardian: true));
    expect(calls, contains('GET /guardian/children/s1/notes'));
    expect(find.byKey(const Key('note_add')), findsNothing);
  });
}
