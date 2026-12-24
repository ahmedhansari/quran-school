import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/modules/messaging_screens.dart';
import 'package:quran_school_app/features/modules/org_stats_screen.dart';
import 'package:quran_school_app/features/modules/reports_screen.dart';
import 'package:quran_school_app/features/modules/transfers_screens.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';
import 'package:quran_school_app/l10n/delegates.dart';

/// Phase 2, the rest of the screens (spec 003 modules 2, 5, 6, 7, 9): server-backed and behind their flags.
void main() {
  late Map<String, Object?> bodies;
  late List<String> calls;
  var teacherAvailable = true;

  Object? reply(RequestOptions o) => switch ('${o.method} ${o.path}') {
        'GET /messaging/contacts' => {
            'items': [
              {
                'student_id': 's1',
                'student_name': 'أحمد',
                'administration': true,
                'teachers': [
                  {'user_id': 'u1', 'name': 'الأستاذ علي'}
                ],
              }
            ]
          },
        'GET /messaging/threads' => {
            'items': [
              {
                'id': 't1', 'student_id': 's1', 'student_name': 'أحمد', 'with_administration': false,
                'last_message': {'body': 'السلام عليكم', 'created_at': '2026-12-24T08:00:00Z'},
                'unread': 2, 'can_send': true, 'teacher_available': teacherAvailable, 'school_can_review': true,
              }
            ]
          },
        'GET /messaging/threads/t1/messages' => {
            'items': [
              {'id': 'm1', 'sender_user_id': 'me', 'body': 'السلام عليكم', 'created_at': '2026-12-24T08:00:00Z'},
            ]
          },
        'POST /messaging/threads' => {'id': 't2', 'student_id': 's1', 'teacher_user_id': 'u1'},
        'GET /transfers' => {
            'items': [
              {'id': 'x1', 'status': 'claimed', 'direction': 'outgoing', 'student_name': 'سعيد', 'created_at': '2026-12-20T00:00:00Z'},
              {'id': 'x2', 'status': 'ready', 'direction': 'incoming', 'created_at': '2026-12-21T00:00:00Z'},
            ]
          },
        'POST /guardian/children/s1/transfer-code' => {'code': 'ABCD2345', 'expires_at': '2026-12-31T00:00:00Z'},
        'POST /transfers/redeem' => {'id': 'x3', 'status': 'claimed'},
        'GET /transfers/x2/summary' => {
            'memorised': <Object>[], 'solid': <Object>[], 'last_new': null, 'source_pages': 12,
            'pages': {'memorised': 12, 'solid': 8},
          },
        'GET /reports/halaqa/h1' => {
            'halaqa_id': 'h1', 'halaqa_name': 'حلقة النور', 'from': '2026-11-25', 'to': '2026-12-24', 'generated_at': '2026-12-24T09:00:00Z',
            'attendance_rate': 0.9, 'new_pages': 12.5, 'solid_pages': 30.0,
            'struggling': [
              {'student_id': 's2', 'name': 'عمر', 'reasons': ['absent']}
            ],
            'students': [
              {'student_id': 's1', 'name': 'أحمد', 'solid_pages': 4.5},
              {'student_id': 's2', 'name': 'عمر', 'solid_pages': 1.0},
            ],
          },
        'GET /organizations/o1/stats' => {
            'organization_id': 'o1', 'from': '2026-11-25', 'to': '2026-12-24',
            'schools': [
              {'school_id': 'a', 'name': 'مدرسة الفرقان', 'suppressed': false, 'students': 40, 'attendance_rate': 0.9, 'new_pages': 100.0, 'solid_pages': 250.0, 'review_success_rate': 0.8},
              {'school_id': 'b', 'name': 'مدرسة صغيرة', 'suppressed': true, 'students': null, 'attendance_rate': null, 'new_pages': null, 'solid_pages': null, 'review_success_rate': null},
            ],
            'total': {'schools': 1, 'students': 40, 'new_pages': 100.0, 'solid_pages': 250.0},
          },
        _ => <String, Object>{},
      };

  Future<void> open(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  setUp(() {
    bodies = {};
    calls = [];
    teacherAvailable = true;
  });

  testWidgets('messaging: the list shows unread, the notice that the school may review, and the chat sends a device id', (tester) async {
    await open(tester, const ThreadsScreen(canStart: true));
    expect(find.text('أحمد'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('قد تراجع المدرسة هذه المحادثات'), findsOneWidget);
    await tap(tester, find.byKey(const Key('thread_t1')));
    expect(find.text('السلام عليكم'), findsWidgets);
    await tester.enterText(find.byKey(const Key('message_field')), 'جزاك الله خيرا');
    await tap(tester, find.byKey(const Key('message_send')));
    final body = bodies['POST /messaging/threads/t1/messages'] as Map;
    expect(body['body'], 'جزاك الله خيرا');
    expect(body['id'], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect(calls, contains('POST /messaging/threads/t1/read'));
  });

  testWidgets('messaging: outside the teacher\'s hours the guardian is told, and a guardian can open a new conversation', (tester) async {
    teacherAvailable = false;
    await open(tester, const ThreadsScreen(canStart: true));
    await tap(tester, find.byKey(const Key('thread_t1')));
    expect(find.text('المعلم خارج ساعات الرد، وسيصلك الرد لاحقا'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const Key('thread_new')));
    await tap(tester, find.byKey(const Key('form_save')));
    expect(bodies['POST /messaging/threads'], {'student_id': 's1'});
  });

  testWidgets('messaging: a teacher or the school cannot start a conversation', (tester) async {
    await open(tester, const ThreadsScreen(canStart: false));
    expect(find.byKey(const Key('thread_new')), findsNothing);
  });

  testWidgets('transfers: the school redeems a code, approves the outgoing one, completes the incoming one', (tester) async {
    await open(tester, const TransfersScreen());
    expect(find.text('سعيد'), findsOneWidget);
    await tap(tester, find.byKey(const Key('approve_x1')));
    expect(calls, contains('POST /transfers/x1/approve'));
    await tap(tester, find.byKey(const Key('complete_x2')));
    expect(calls, contains('POST /transfers/x2/complete'));
    await tap(tester, find.byKey(const Key('transfer_redeem')));
    await tester.enterText(find.byKey(const Key('field_code')), 'abcd2345');
    await tap(tester, find.byKey(const Key('form_save')));
    expect(bodies['POST /transfers/redeem'], {'code': 'ABCD2345'});
  });

  testWidgets('transfers: the guardian gets a one-time code to give the new school', (tester) async {
    await open(tester, const Scaffold(body: GuardianTransferTile(studentId: 's1', name: 'أحمد')));
    await tap(tester, find.byKey(const Key('transfer_code_s1')));
    expect(find.text('ABCD2345'), findsOneWidget);
  });

  testWidgets('reports: shows the halaqa figures and the struggling students, and builds a PDF', (tester) async {
    await open(tester, const HalaqaReportScreen(halaqaId: 'h1', halaqaName: 'حلقة النور'));
    expect(find.text('حلقة النور'), findsWidgets);
    expect(find.text('عمر'), findsWidgets);
    expect(find.byKey(const Key('report_print')), findsOneWidget);
    final ctx = tester.element(find.byType(HalaqaReportScreen));
    final data = (reply(RequestOptions(method: 'GET', path: '/reports/halaqa/h1'))! as Map).cast<String, Object?>();
    final bytes = await tester.runAsync(() async => halaqaReportPdf(
          data,
          AppLocalizations.of(ctx)!,
          regular: await rootBundle.load('assets/fonts/Cairo-Regular.ttf'),
          bold: await rootBundle.load('assets/fonts/Cairo-Bold.ttf'),
        ));
    expect(String.fromCharCodes(bytes!.take(4)), '%PDF');
  });

  testWidgets('org stats: a small group shows no numbers, and the total counts only the schools shown', (tester) async {
    await open(tester, const OrgStatsScreen(organizationId: 'o1'));
    expect(find.text('مدرسة الفرقان'), findsOneWidget);
    expect(find.text('مدرسة صغيرة'), findsOneWidget);
    expect(find.text('لا تظهر الأرقام لمجموعة صغيرة'), findsOneWidget);
    expect(find.textContaining('250'), findsWidgets);
  });
}
