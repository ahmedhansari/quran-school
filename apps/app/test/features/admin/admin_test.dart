import 'package:quran_school_app/l10n/delegates.dart';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/admin/admin_screen.dart';
import 'package:quran_school_app/features/admin/import_screen.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

const _halaqat = [
  {'id': 'h1', 'name': 'حلقة الفجر', 'level': null, 'max_students': 20, 'status': 'active'},
];

void main() {
  late List<String> calls;
  late Map<String, Object?> bodies;
  var offline = false;

  Object? reply(RequestOptions o) => switch ('${o.method} ${o.path}') {
        'GET /students' => {
            'items': [
              {'id': 's1', 'full_name': 'أحمد', 'gender': 'm', 'status': 'active', 'enrollments': <Object>[]},
              {
                'id': 's2',
                'full_name': 'مريم',
                'gender': 'f',
                'status': 'active',
                'enrollments': [{'id': 'e1', 'halaqa_id': 'h1'}]
              },
            ],
            'page': 1,
            'page_size': 50,
            'total': 2,
          },
        'GET /halaqat' => _halaqat,
        'GET /staff' => {
            'items': [
              {'user_id': 'u1', 'role': 'teacher', 'display_name': 'الأستاذ علي', 'phone': '+218911111111', 'halaqa_ids': ['h1']},
            ]
          },
        'POST /staff' => {'user_id': 'u2', 'setup_code': 'ABCD-EFGH'},
        'GET /members/u1/devices' => {
            'items': [{'device_id': 'dev-1', 'revoked': false}]
          },
        'POST /imports' => {'id': 'i1', 'status': 'pending'},
        'GET /imports/i1' => {
            'status': 'preview',
            'valid_count': 3,
            'teacher_valid_count': 1,
            'guardian_count': 2,
            'error_count': 1,
            'errors': [{'sheet': 'الطلاب', 'row': 4, 'code': 'UNKNOWN_HALAQA', 'column': 'الحلقة'}],
          },
        'POST /imports/i1/commit' => {
            'setup_codes': [{'guardian_name': 'أبو أحمد', 'phone': '+218922222222', 'code': 'WXYZ-1234', 'students': ['أحمد']}],
            'teacher_codes': <Object>[],
          },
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
        if (offline) return handler.reject(DioException.connectionError(requestOptions: options, reason: 'off'));
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: reply(options)));
      }));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(dio),
        pickWorkbookProvider.overrideWithValue(() async => XFile.fromData(Uint8List.fromList([1, 2, 3]), name: 'school.xlsx')),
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
    offline = false;
  });

  testWidgets('adds a student', (tester) async {
    await open(tester, const AdminScreen());
    expect(find.text('أحمد'), findsOneWidget);
    await tap(tester, find.byKey(const Key('admin_add')));
    await tester.enterText(find.byKey(const Key('field_full_name')), 'يوسف');
    await tap(tester, find.byKey(const Key('form_save')));
    expect(bodies['POST /students'], {'full_name': 'يوسف', 'gender': 'm'});
  });

  testWidgets('will not save a form with an empty required field', (tester) async {
    await open(tester, const AdminScreen());
    await tap(tester, find.byKey(const Key('admin_add')));
    await tap(tester, find.byKey(const Key('form_save')));
    expect(calls, isNot(contains('POST /students')));
  });

  testWidgets('enrols a student in a halaqa and ends an enrolment', (tester) async {
    await open(tester, const AdminScreen());
    await tap(tester, find.byKey(const Key('menu_s1')));
    await tap(tester, find.text('تسجيل في حلقة'));
    await tap(tester, find.byKey(const Key('form_save')));
    expect(bodies['POST /halaqat/h1/enrollments'], {'student_id': 's1'});

    await tap(tester, find.byKey(const Key('menu_s2')));
    await tap(tester, find.text('إنهاء التسجيل في الحلقة'));
    await tap(tester, find.byKey(const Key('confirm_yes')));
    expect(calls, contains('POST /enrollments/e1/end'));
  });

  testWidgets('adding a teacher shows the activation code once', (tester) async {
    await open(tester, const AdminScreen());
    await tap(tester, find.text('المعلمون'));
    await tap(tester, find.byKey(const Key('admin_add')));
    await tester.enterText(find.byKey(const Key('field_display_name')), 'الأستاذة سعاد');
    await tester.enterText(find.byKey(const Key('field_phone')), '0913333333');
    await tap(tester, find.byKey(const Key('form_save')));
    expect(bodies['POST /staff'], {'display_name': 'الأستاذة سعاد', 'phone': '0913333333', 'role': 'teacher'});
    expect(find.textContaining('ABCD-EFGH'), findsOneWidget);
  });

  testWidgets('withdraws a lost device after a confirmation', (tester) async {
    await open(tester, const AdminScreen());
    await tap(tester, find.text('المعلمون'));
    await tap(tester, find.byKey(const Key('menu_u1')));
    await tap(tester, find.text('الأجهزة'));
    await tap(tester, find.byKey(const Key('revoke_dev-1')));
    await tap(tester, find.byKey(const Key('confirm_yes')));
    expect(calls, contains('POST /members/u1/devices/dev-1/revoke'));
  });

  testWidgets('assigns a teacher to a halaqa', (tester) async {
    await open(tester, const AdminScreen());
    await tap(tester, find.text('الحلقات'));
    await tap(tester, find.byKey(const Key('menu_h1')));
    await tap(tester, find.text('تعيين معلم'));
    await tap(tester, find.byKey(const Key('form_save')));
    expect(bodies['POST /halaqat/h1/teachers'], {'user_id': 'u1', 'is_primary': true});
  });

  testWidgets('says so when there is no connection', (tester) async {
    offline = true;
    await open(tester, const AdminScreen());
    expect(find.textContaining('لا يوجد اتصال'), findsOneWidget);
  });

  testWidgets('imports a workbook: preview with Arabic errors, save, then the codes', (tester) async {
    await open(tester, const ImportScreen());
    await tap(tester, find.byKey(const Key('import_pick')));
    expect(find.textContaining('الحلقة غير موجودة'), findsOneWidget);
    expect(calls, isNot(contains('POST /imports/i1/commit')));
    await tap(tester, find.byKey(const Key('import_commit')));
    expect(find.textContaining('WXYZ-1234'), findsOneWidget);
    expect(find.byKey(const Key('import_print_codes')), findsOneWidget);
  });
}
