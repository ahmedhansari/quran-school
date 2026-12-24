import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/modules/notes_screen.dart';
import 'package:quran_school_app/features/modules/voice_recorder.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';
import 'package:quran_school_app/l10n/delegates.dart';

class FakeRecorder implements VoiceRecorder {
  bool allowed = true;
  int starts = 0;
  int stops = 0;
  int seconds = 12;

  @override
  Future<bool> start() async {
    starts++;
    return allowed;
  }

  @override
  Future<VoiceTake?> stop() async {
    stops++;
    return VoiceTake(bytes: Uint8List.fromList([1, 2, 3]), seconds: seconds, mime: 'audio/mp4');
  }

  @override
  Future<void> cancel() async {}
}

void main() {
  late FakeRecorder recorder;
  late List<FormData> sent;
  var failFirst = false;

  Future<void> open(WidgetTester tester) async {
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
        if (o.method == 'POST' && o.path == '/notes/audio') {
          sent.add(o.data as FormData);
          if (failFirst && sent.length == 1) return h.reject(DioException.connectionError(requestOptions: o, reason: 'offline'));
        }
        h.resolve(Response(requestOptions: o, data: o.method == 'GET' ? {'items': <Object>[]} : {'status': 'accepted'}));
      }));
    await tester.pumpWidget(ProviderScope(
      overrides: [apiClientProvider.overrideWithValue(dio), voiceRecorderProvider.overrideWithValue(recorder)],
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: const NotesScreen(studentId: 's1', name: 'أحمد', canWrite: true),
      ),
    ));
    await tester.pumpAndSettle();
  }

  setUp(() {
    recorder = FakeRecorder();
    sent = [];
    failFirst = false;
  });

  Future<void> record(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('note_voice')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('voice_record')));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byKey(const Key('voice_stop')));
    await tester.pumpAndSettle();
  }

  testWidgets('records, then sends the recording once with an id made on the device', (tester) async {
    await open(tester);
    await record(tester);
    await tester.tap(find.byKey(const Key('voice_send')));
    await tester.pumpAndSettle();
    final form = sent.single;
    final fields = {for (final f in form.fields) f.key: f.value};
    expect(fields['student_id'], 's1');
    expect(fields['seconds'], '12');
    expect(fields['id'], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect(form.files.single.value.contentType.toString(), 'audio/mp4');
    expect(find.byKey(const Key('voice_send')), findsNothing);
  });

  testWidgets('a failed send keeps the recording for a retry that uses the same id', (tester) async {
    failFirst = true;
    await open(tester);
    await record(tester);
    await tester.tap(find.byKey(const Key('voice_send')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('voice_send')), findsOneWidget);
    await tester.tap(find.byKey(const Key('voice_send')));
    await tester.pumpAndSettle();
    expect(sent, hasLength(2));
    expect(sent[0].fields.firstWhere((f) => f.key == 'id').value, sent[1].fields.firstWhere((f) => f.key == 'id').value);
  });

  testWidgets('without the microphone permission nothing is recorded', (tester) async {
    recorder.allowed = false;
    await open(tester);
    await tester.tap(find.byKey(const Key('note_voice')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('voice_record')));
    await tester.pumpAndSettle();
    expect(find.text('لا يوجد إذن للميكروفون'), findsOneWidget);
    expect(find.byKey(const Key('voice_stop')), findsNothing);
  });

  testWidgets('a recording stops by itself at 60 seconds', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('note_voice')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('voice_record')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 61));
    expect(recorder.stops, 1);
    expect(find.byKey(const Key('voice_send')), findsOneWidget);
  });
}
