import 'package:quran_school_app/l10n/delegates.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/api/api_client.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/guardian/guardian_home.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

const _replies = <String, Object>{
  '/guardian/children': {
    'items': [
      {'id': 's1', 'full_name': 'أحمد', 'halaqa_name': 'حلقة الفجر'},
      {'id': 's2', 'full_name': 'مريم', 'halaqa_name': null},
    ]
  },
  '/guardian/children/s1/timeline': {
    'days': [
      {
        'date': '2026-12-20',
        'attendance': [{'slot': 1, 'status': 'late'}],
        'recitations': [
          {
            'type': 'new', 'from_surah': 1, 'from_ayah': 1, 'from_surah_name': 'الفاتحة', 'to_surah': 1, 'to_ayah': 7,
            'to_surah_name': 'الفاتحة', 'grade': 5, 'note': 'أحسنت', 'error_tags': ['tajweed'],
          }
        ],
      }
    ]
  },
  '/guardian/children/s1/progress': {
    'total_pages': 12.5, 'solid_pages': 8,
    'weeks': [{'week_end': '2026-12-13', 'total_pages': 10, 'solid_pages': 6}, {'week_end': '2026-12-20', 'total_pages': 12.5, 'solid_pages': 8}],
  },
  '/guardian/notifications': {
    'items': [
      {'id': 'n1', 'kind': 'absence', 'student_id': 's1', 'data': {'student_name': 'أحمد', 'date': '2026-12-19'}, 'read_at': null},
      {'id': 'n2', 'kind': 'weekly', 'student_id': 's1', 'data': {'student_name': 'أحمد', 'date': '2026-12-19', 'present': 4, 'absent': 1, 'recitations': 6}, 'read_at': '2026-12-19T18:00:00Z'},
    ]
  },
  '/guardian/notification-prefs': {'frequency': 'daily'},
};

void main() {
  late List<String> calls;
  var offline = false;
  var disabled = false;

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        calls.add('${options.method} ${options.path}');
        if (offline) return handler.reject(DioException.connectionError(requestOptions: options, reason: 'off'));
        if (disabled) {
          return handler.reject(DioException.badResponse(
              statusCode: 403, requestOptions: options, response: Response(requestOptions: options, statusCode: 403, data: {'error': {'code': 'FEATURE_DISABLED'}})));
        }
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: _replies[options.path] ?? <String, Object>{}));
      }));
    await tester.pumpWidget(ProviderScope(
      overrides: [apiClientProvider.overrideWithValue(dio)],
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: const Scaffold(body: SingleChildScrollView(child: GuardianHome())),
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
    offline = false;
    disabled = false;
  });

  testWidgets('lists the children and opens a timeline with attendance, ranges, grade and note', (tester) async {
    await open(tester);
    expect(find.text('حلقة الفجر'), findsOneWidget);
    expect(find.text('مريم'), findsOneWidget);
    await tap(tester, find.text('أحمد'));
    expect(find.text('متأخر'), findsOneWidget);
    expect(find.text('حفظ جديد: الفاتحة 1–7'), findsOneWidget);
    expect(find.textContaining('التقدير 5'), findsOneWidget);
    expect(find.textContaining('أحسنت'), findsOneWidget);
    expect(find.textContaining('تجويد'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('متأخر'))), TextDirection.rtl);
  });

  testWidgets('the progress tab shows memorised and solid pages with a curve', (tester) async {
    await open(tester);
    await tap(tester, find.text('أحمد'));
    await tap(tester, find.text('التقدم'));
    expect(find.text('المحفوظ: 12.5 صفحة'), findsOneWidget);
    expect(find.text('الثابت: 8 صفحة'), findsOneWidget);
    expect(find.byKey(const Key('progress-chart')), findsOneWidget);
  });

  testWidgets('notifications are listed and marked as read when opened', (tester) async {
    await open(tester);
    await tap(tester, find.byKey(const Key('open-notifications')));
    expect(find.textContaining('غاب أحمد'), findsOneWidget);
    expect(find.textContaining('حضر 4'), findsOneWidget);
    await tap(tester, find.textContaining('غاب أحمد'));
    expect(calls, contains('POST /guardian/notifications/n1/read'));
  });

  testWidgets('the guardian chooses how often summaries come', (tester) async {
    await open(tester);
    await tap(tester, find.byKey(const Key('open-notifications')));
    await tap(tester, find.text('أسبوعي'));
    expect(calls, contains('PUT /guardian/notification-prefs'));
  });

  testWidgets('says so when offline, and retries on request', (tester) async {
    offline = true;
    await open(tester);
    expect(find.text('تعذر الاتصال بالخادم. تحقق من الإنترنت.'), findsOneWidget);
    offline = false;
    await tap(tester, find.text('إعادة المحاولة'));
    expect(find.text('أحمد'), findsOneWidget);
  });

  testWidgets('says so when the school has not switched the service on', (tester) async {
    disabled = true;
    await open(tester);
    expect(find.text('خدمة ولي الأمر غير مفعلة في مدرستك بعد.'), findsOneWidget);
  });
}
