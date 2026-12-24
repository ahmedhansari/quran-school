import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/modules/exam_outbox.dart';
import 'package:quran_school_app/features/modules/exams_screens.dart';
import 'package:quran_school_app/features/modules/modules_screen.dart';
import 'package:quran_school_app/features/modules/staff_attendance_screen.dart';
import 'package:quran_school_app/features/modules/waiting_list_screen.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';
import 'package:quran_school_app/l10n/delegates.dart';

/// Phase 2 screens (spec 003): each one is behind its feature flag, and talks to the server only.
void main() {
  late List<String> calls;
  late Map<String, Object?> bodies;
  var features = <String, bool>{};

  Object? reply(RequestOptions o) => switch ('${o.method} ${o.path}') {
        'GET /me/features' => {'sch1': features},
        'GET /exams/ready' => {
            'items': [
              {'student_id': 's1', 'full_name': 'أحمد', 'unit_juz': 1, 'solid_pages': 21.0, 'units_ready': 1},
            ]
          },
        'GET /staff' => {
            'items': [
              {'user_id': 'u1', 'role': 'teacher', 'display_name': 'الأستاذ علي', 'phone': '+218911111111', 'halaqa_ids': <String>[]},
            ]
          },
        'GET /exams/settings' => {'unit_juz': 1, 'pass_mark': 70},
        'GET /exams/gap' => {
            'items': [
              {'result_id': 'r1', 'student_id': 's1', 'student_name': 'أحمد', 'committee_score': 80, 'teacher_average': 93.3, 'gap': 13.3, 'sample': 3},
            ]
          },
        'GET /exams/assignments' => {
            'items': [
              {'id': 'a1', 'student_id': 's1', 'student_name': 'أحمد', 'unit_juz': 1, 'status': 'assigned'},
            ]
          },
        'POST /exams/results' => {'id': 'x', 'status': 'accepted', 'outcome': 'pass'},
        'GET /staff-attendance' => {
            'date': '2026-12-24',
            'items': [
              {'user_id': 'u1', 'name': 'الأستاذ علي', 'role': 'teacher', 'status': 'present', 'recorded_today': true},
            ]
          },
        'GET /waiting-list' => {
            'items': [
              {'id': 'w1', 'student_name': 'يوسف', 'guardian_name': 'أبو يوسف', 'guardian_phone': '+218921000001', 'status': 'waiting', 'rank': 1},
              {'id': 'w2', 'student_name': 'عمر', 'guardian_name': 'أبو عمر', 'guardian_phone': '+218921000002', 'status': 'rejected', 'rank': null},
            ]
          },
        'GET /halaqat' => <Object>[],
        _ => <String, Object>{},
      };

  Future<void> open(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        final key = '${options.method} ${options.path}';
        calls.add(key);
        bodies[key] = options.data;
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: reply(options)));
      }));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(dio),
        examOutboxProvider.overrideWith((ref) async => null),
        apiConfigProvider.overrideWithValue(ApiConfig(baseUrl: 'http://test', appVersion: '1.0.0', deviceIdProvider: () async => 'dev-test')),
      ],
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

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  setUp(() {
    calls = [];
    bodies = {};
    features = {};
  });

  testWidgets('shows only the modules the school switched on, and none by default', (tester) async {
    await open(tester, const ModulesScreen(schoolId: 'sch1'));
    expect(find.byKey(const Key('module_exams')), findsNothing);
    expect(find.byKey(const Key('module_staff_attendance')), findsNothing);
    expect(find.text('لا توجد وحدات مفعّلة لمدرستك'), findsOneWidget);

    features = {'exams': true, 'waiting_list': true, 'staff_attendance': false};
    await open(tester, const ModulesScreen(schoolId: 'sch1'));
    expect(find.byKey(const Key('module_exams')), findsOneWidget);
    expect(find.byKey(const Key('module_waiting_list')), findsOneWidget);
    expect(find.byKey(const Key('module_staff_attendance')), findsNothing);
  });

  testWidgets('exams: lists who is ready, assigns an examiner, and saves the settings', (tester) async {
    await open(tester, const ExamsAdminScreen());
    expect(find.text('أحمد'), findsOneWidget);
    await tap(tester, find.byKey(const Key('assign_s1')));
    await tap(tester, find.byKey(const Key('form_save')));
    expect(bodies['POST /exams/assignments'], {'student_id': 's1', 'examiner_user_id': 'u1'});

    await tap(tester, find.text('الإعدادات'));
    await tester.enterText(find.byKey(const Key('pass_mark')), '75');
    await tap(tester, find.byKey(const Key('save_settings')));
    expect(bodies['PUT /exams/settings'], {'unit_juz': 1, 'pass_mark': 75});

    await tap(tester, find.text('الفجوة'));
    expect(find.textContaining('13'), findsWidgets);
  });

  testWidgets('exams: the examiner records a result with an id made on the device', (tester) async {
    await open(tester, const MyExamsScreen());
    await tap(tester, find.byKey(const Key('record_s1')));
    await tester.enterText(find.byKey(const Key('field_score')), '85');
    await tester.enterText(find.byKey(const Key('field_from_surah')), '78');
    await tester.enterText(find.byKey(const Key('field_from_ayah')), '1');
    await tester.enterText(find.byKey(const Key('field_to_surah')), '114');
    await tester.enterText(find.byKey(const Key('field_to_ayah')), '6');
    await tap(tester, find.byKey(const Key('form_save')));
    final body = bodies['POST /exams/results'] as Map;
    expect(body['student_id'], 's1');
    expect(body['score'], 85);
    expect([body['from_surah'], body['from_ayah'], body['to_surah'], body['to_ayah']], [78, 1, 114, 6]);
    expect(body['id'], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect(body['device_id'], isNotEmpty);
  });

  testWidgets('staff attendance: everyone starts present; a change is sent as a new record', (tester) async {
    await open(tester, const StaffAttendanceScreen());
    expect(find.text('الأستاذ علي'), findsOneWidget);
    expect(find.text('سجّل اليوم'), findsOneWidget);
    await tap(tester, find.byKey(const Key('status_u1_absent')));
    final body = bodies['POST /staff-attendance'] as Map;
    expect([body['user_id'], body['status'], body['session_date']], ['u1', 'absent', '2026-12-24']);
    expect(body['id'], isNotEmpty);
  });

  testWidgets('waiting list: adds a request, accepts the first, and keeps decided ones visible', (tester) async {
    await open(tester, const WaitingListScreen());
    expect(find.text('يوسف'), findsOneWidget);
    expect(find.text('عمر'), findsOneWidget);
    await tap(tester, find.byKey(const Key('accept_w1')));
    expect(calls, contains('POST /waiting-list/w1/accept'));
    expect(find.byKey(const Key('accept_w2')), findsNothing); // already decided

    await tap(tester, find.byKey(const Key('waiting_add')));
    await tester.enterText(find.byKey(const Key('field_student_name')), 'خالد الطالب');
    await tester.enterText(find.byKey(const Key('field_guardian_name')), 'والد خالد');
    await tester.enterText(find.byKey(const Key('field_guardian_phone')), '+218921000003');
    await tap(tester, find.byKey(const Key('form_save')));
    expect(bodies['POST /waiting-list'], {'student_name': 'خالد الطالب', 'guardian_name': 'والد خالد', 'guardian_phone': '+218921000003', 'gender': 'm'});
  });
}
