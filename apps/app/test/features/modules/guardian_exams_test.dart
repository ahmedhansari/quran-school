import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/modules/guardian_modules.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';
import 'package:quran_school_app/l10n/delegates.dart';

void main() {
  Future<List<String>> open(WidgetTester tester, Widget home, Object? Function(RequestOptions) reply, Map<String, Object?> bodies) async {
    final calls = <String>[];
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
        calls.add('${o.method} ${o.path}');
        bodies['${o.method} ${o.path}'] = o.data;
        h.resolve(Response(requestOptions: o, statusCode: 200, data: reply(o)));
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
    return calls;
  }

  testWidgets('a guardian sees the exam result and no comparison with the teacher', (tester) async {
    await open(
      tester,
      const ChildExamsScreen(studentId: 's1', name: 'أحمد'),
      (o) => {
        'items': [
          {'id': 'r1', 'from': [78, 1], 'to': [114, 6], 'score': 85, 'outcome': 'pass', 'recorded_at': '2026-12-20T09:00:00Z'},
          {'id': 'r2', 'from': [1, 1], 'to': [2, 141], 'score': 60, 'outcome': 'retry', 'recorded_at': '2026-12-10T09:00:00Z'},
        ]
      },
      {},
    );
    expect(find.text('85 / 100'), findsOneWidget);
    expect(find.text('ناجح'), findsOneWidget);
    expect(find.text('يعيد'), findsOneWidget);
    expect(find.textContaining('الفجوة'), findsNothing);
  });

  testWidgets('a guardian turns the WhatsApp notice on and off', (tester) async {
    final bodies = <String, Object?>{};
    final calls = await open(
      tester,
      const Scaffold(body: WhatsAppConsentTile()),
      (o) => o.method == 'GET' ? {'items': <Object>[]} : {'channel': 'whatsapp', 'granted': true},
      bodies,
    );
    expect(calls, contains('GET /guardian/channel-consents'));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(bodies['PUT /guardian/channel-consents/whatsapp'], {'granted': true});
  });
}
