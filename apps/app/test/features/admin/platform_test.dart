import 'package:quran_school_app/l10n/delegates.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/auth/auth_api.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/admin/admin_screen.dart';
import 'package:quran_school_app/features/platform_admin/platform_screen.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

void main() {
  late List<String> calls;
  late Map<String, Object?> bodies;

  Object? reply(RequestOptions o) => switch ('${o.method} ${o.path}') {
        'GET /platform/schools' => {
            'items': [
              {'id': 's1', 'name': 'مدرسة النور', 'organization_id': null, 'features': {'daily_record_v1': false, 'guardian_portal': true}},
            ]
          },
        'GET /platform/organizations' => {
            'items': [
              {'id': 'o1', 'name': 'الأوقاف'}
            ]
          },
        'POST /schools' => {'school': {'id': 's2'}, 'admin_setup_code': 'ABCD-EFGH'},
        'GET /halaqat' => [
            {
              'id': 'h1',
              'name': 'حلقة الفجر',
              'level': null,
              'max_students': 20,
              'status': 'active',
              'schedule': [{'day': 1, 'slot': 1, 'start_time': '05:30'}],
            }
          ],
        'GET /schools/s1' => {'id': 's1', 'name': 'مدرسة النور', 'study_days': [0, 1], 'weekly_summary_day': 6},
        'GET /staff' => {'items': <Object>[]},
        'GET /students' => {'items': <Object>[], 'total': 0, 'page': 1, 'page_size': 50},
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

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  setUp(() {
    calls = [];
    bodies = {};
  });

  test('the platform admin mark survives storing the profile', () {
    final profile = Profile.fromJson({'user_id': 'u', 'display_name': 'x', 'memberships': <Object>[], 'is_platform_admin': true});
    expect(Profile.fromJson(profile.toJson()).isPlatformAdmin, isTrue);
    expect(Profile.fromJson({'user_id': 'u', 'display_name': 'x', 'memberships': <Object>[]}).isPlatformAdmin, isFalse);
  });

  testWidgets('switches a service on for one school', (tester) async {
    await open(tester, const PlatformScreen());
    expect(find.text('مدرسة النور'), findsOneWidget);
    await tap(tester, find.byKey(const Key('feature_s1_daily_record_v1')));
    expect(bodies['PUT /schools/s1/features/daily_record_v1'], {'enabled': true});
  });

  testWidgets('creates a school and shows its administrator code once', (tester) async {
    await open(tester, const PlatformScreen());
    await tap(tester, find.byKey(const Key('add_school')));
    await tester.enterText(find.byKey(const Key('field_name')), 'مدرسة الهدى');
    await tester.enterText(find.byKey(const Key('field_display_name')), 'المدير سالم');
    await tester.enterText(find.byKey(const Key('field_phone')), '0914444444');
    await tap(tester, find.byKey(const Key('form_save')));
    expect(bodies['POST /schools'], {
      'name': 'مدرسة الهدى',
      'admin': {'display_name': 'المدير سالم', 'phone': '0914444444'},
    });
    expect(find.textContaining('ABCD-EFGH'), findsOneWidget);
  });

  testWidgets('adds a second weekly session to a halaqa', (tester) async {
    await open(tester, const AdminScreen());
    await tap(tester, find.text('الحلقات'));
    await tap(tester, find.byKey(const Key('menu_h1')));
    await tap(tester, find.text('المواعيد'));
    expect(find.textContaining('05:30'), findsOneWidget);
    await tap(tester, find.byKey(const Key('add_session')));
    await tester.enterText(find.byKey(const Key('field_start_time')), '9:5');
    await tap(tester, find.byKey(const Key('form_save')));
    expect(find.text('اكتب الوقت هكذا 16:30'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('field_start_time')), '16:00');
    await tap(tester, find.byKey(const Key('form_save')));
    await tap(tester, find.byKey(const Key('save_schedule')));
    expect(bodies['PATCH /halaqat/h1'], {
      'schedule': [
        {'day': 1, 'slot': 1, 'start_time': '05:30'},
        {'day': 1, 'slot': 2, 'start_time': '16:00'},
      ],
    });
  });

  testWidgets('the school admin changes the name, study days and weekly summary day', (tester) async {
    await open(tester, const AdminScreen(schoolId: 's1'));
    await tap(tester, find.byKey(const Key('school_settings')));
    await tester.enterText(find.byKey(const Key('school_name')), 'مدرسة الفتح');
    await tap(tester, find.byKey(const Key('study_day_2')));
    await tap(tester, find.byKey(const Key('save_settings')));
    expect(bodies['PATCH /schools/s1'], {'name': 'مدرسة الفتح', 'study_days': [0, 1, 2], 'weekly_summary_day': 6});
  });
}
