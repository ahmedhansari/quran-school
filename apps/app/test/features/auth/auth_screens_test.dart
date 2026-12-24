import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/flags/feature_flags.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/app.dart';
import 'package:quran_school_app/core/auth/auth_api.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/features/auth/qr_scanner.dart';
import 'package:quran_school_app/features/sync/sync_providers.dart';

import 'fake_auth.dart';

void main() {
  late Device device;

  setUp(() => device = Device());
  tearDown(() => device.db.close());

  Future<void> open(WidgetTester tester, {bool web = false, QrScanner? scanner}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...device.overrides(web: web),
        // Background sync and the database stream have their own tests.
        syncSchedulerProvider.overrideWithValue(null),
        qrScannerProvider.overrideWithValue(scanner),
        // Both modules are switched on for these tests; the flags have their own tests.
        featureFlagsProvider.overrideWith((ref) async => {'daily_record_v1': true, 'guardian_portal': true}),
      ],
      child: const QuranSchoolApp(),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, String key, String text) => tester.enterText(find.byKey(Key(key)), text);
  Future<void> press(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<void> pin(WidgetTester tester, String digits) async {
    for (final d in digits.split('')) {
      await tester.tap(find.byKey(Key('pin-$d')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('login is Arabic, right to left, and requires both fields', (tester) async {
    await open(tester);
    expect(find.text('المدرسة القرآنية'), findsOneWidget);
    expect(find.text('رقم الهاتف'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('دخول'))), TextDirection.rtl);
    await press(tester, 'دخول');
    expect(find.text('هذا الحقل مطلوب'), findsNWidgets(2));
    expect(device.api.calls, isEmpty);
  });

  testWidgets('teacher signs in, repeats a PIN, and reaches home', (tester) async {
    await open(tester);
    await fill(tester, 'phone', '0912345678');
    await fill(tester, 'password', 'password-1');
    await press(tester, 'دخول');
    expect(device.api.calls, ['login 0912345678 password-1']);
    expect(find.text('أنشئ رمز قفل من 4 أرقام'), findsOneWidget);
    await pin(tester, '1234');
    expect(find.text('أعد إدخال الرمز للتأكيد'), findsOneWidget);
    await pin(tester, '9999');
    expect(find.text('الرمزان غير متطابقين. حاول من جديد.'), findsOneWidget);
    await pin(tester, '1234');
    await pin(tester, '1234');
    expect(find.text('مدرسة النور'), findsOneWidget);
    expect(find.text('المزامنة'), findsOneWidget);
  });

  testWidgets('shows why sign in failed', (tester) async {
    await open(tester);
    await fill(tester, 'phone', '0912345678');
    await fill(tester, 'password', 'wrong');
    for (final (error, message) in [
      (AuthError.invalidCredentials, 'رقم الهاتف أو كلمة المرور غير صحيحة.'),
      (AuthError.throttled, 'محاولات كثيرة. حاول مرة أخرى بعد 15 دقيقة.'),
      (AuthError.offline, 'تعذر الاتصال بالخادم. تحقق من الإنترنت.'),
    ]) {
      device.api.failure = AuthFailure(error);
      await press(tester, 'دخول');
      expect(find.text(message), findsOneWidget);
    }
  });

  testWidgets('guardian links with the school code', (tester) async {
    device.api.result = sessionOf(const [guardianAt]);
    await open(tester);
    await press(tester, 'أنا ولي أمر ولدي كود ربط');
    await fill(tester, 'code', 'K7QM-2XPA');
    await fill(tester, 'name', 'أبو أحمد');
    await fill(tester, 'phone', '0912345678');
    await fill(tester, 'password', 'password-1');
    await fill(tester, 'confirm', 'password-2');
    await press(tester, 'ربط الحساب');
    expect(find.text('كلمتا المرور غير متطابقتين'), findsOneWidget);
    await fill(tester, 'confirm', 'password-1');
    await press(tester, 'ربط الحساب');
    expect(device.api.calls, ['link K7QM-2XPA 0912345678 password-1 أبو أحمد']);
  });

  testWidgets('T035: scanning the QR on the slip fills in the code', (tester) async {
    device.api.result = sessionOf(const [guardianAt]);
    await open(tester, scanner: (context) async => ' K7QM-2XPA\n');
    await press(tester, 'أنا ولي أمر ولدي كود ربط');
    await tester.tap(find.byKey(const Key('scan-qr')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(find.byKey(const Key('code'))).controller!.text, 'K7QM-2XPA');
  });

  testWidgets('T035: a cancelled scan leaves the code as it was', (tester) async {
    await open(tester, scanner: (context) async => null);
    await press(tester, 'أنا ولي أمر ولدي كود ربط');
    await fill(tester, 'code', 'ABCD-EFGH');
    await tester.tap(find.byKey(const Key('scan-qr')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(find.byKey(const Key('code'))).controller!.text, 'ABCD-EFGH');
  });

  testWidgets('a new teacher activates the account with a setup code', (tester) async {
    await open(tester);
    await press(tester, 'لدي كود تفعيل، أو نسيت كلمة المرور');
    await fill(tester, 'code', 'ABCD-EFGH');
    await fill(tester, 'phone', '0912345678');
    await fill(tester, 'password', 'short');
    await fill(tester, 'confirm', 'short');
    await press(tester, 'تفعيل الحساب');
    expect(find.text('8 أحرف على الأقل'), findsOneWidget);
    await fill(tester, 'password', 'password-1');
    await fill(tester, 'confirm', 'password-1');
    await press(tester, 'تفعيل الحساب');
    expect(device.api.calls, ['setup ABCD-EFGH 0912345678 password-1']);
  });

  testWidgets('two roles: pick one', (tester) async {
    device.api.result = sessionOf(const [teacherAt, guardianAt]);
    await open(tester);
    await fill(tester, 'phone', '0912345678');
    await fill(tester, 'password', 'password-1');
    await press(tester, 'دخول');
    expect(find.text('بأي صفة تدخل؟'), findsOneWidget);
    expect(find.text('ولي أمر'), findsOneWidget);
    await press(tester, 'معلم');
    expect(find.text('أنشئ رمز قفل من 4 أرقام'), findsOneWidget);
  });

  testWidgets('on web a teacher is sent to the app', (tester) async {
    await open(tester, web: true);
    await fill(tester, 'phone', '0912345678');
    await fill(tester, 'password', 'password-1');
    await press(tester, 'دخول');
    expect(find.text('استعمل التطبيق'), findsOneWidget);
    await press(tester, 'تسجيل الخروج');
    expect(find.text('دخول'), findsOneWidget);
  });

  testWidgets('a teacher sees their halaqat and opens one', (tester) async {
    await device.db.into(device.db.halaqat).insert(HalaqatCompanion.insert(id: 'h-1', name: 'حلقة الفجر'));
    await open(tester);
    await fill(tester, 'phone', '0912345678');
    await fill(tester, 'password', 'password-1');
    await press(tester, 'دخول');
    await pin(tester, '1234');
    await pin(tester, '1234');
    expect(find.text('حلقاتي'), findsOneWidget);
    await press(tester, 'حلقة الفجر');
    expect(find.text('لا يوجد طلاب في هذه الحلقة.'), findsOneWidget);
  });
}
