// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Quran School';

  @override
  String get hijriDateLabel => 'Hijri Date';

  @override
  String get gregorianDateLabel => 'Gregorian Date';

  @override
  String get hijriApproximateLabel => 'Approximate (Umm al-Qura)';

  @override
  String get hijriOfficialLabel => 'Official (Libyan Awqaf)';

  @override
  String get hijriMonthStartsAdminTitle => 'Hijri Month Starts Administration';

  @override
  String get hijriYearLabel => 'Hijri Year';

  @override
  String get hijriMonthLabel => 'Hijri Month';

  @override
  String get gregorianStartDateLabel => 'Gregorian Start Date';

  @override
  String get saveButton => 'Save';

  @override
  String get addMonthStartButton => 'Add Month Start';

  @override
  String get updateRequiredTitle => 'Update the app';

  @override
  String get updateRequiredMessage =>
      'This version of the app is no longer supported. Please update to the latest version to continue.';

  @override
  String get updateRequiredRetryButton => 'Try again';

  @override
  String get syncTitle => 'المزامنة';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سجل غير مرسل',
      many: '$count سجلاً غير مرسل',
      few: '$count سجلات غير مرسلة',
      two: 'سجلان غير مرسلين',
      one: 'سجل واحد غير مرسل',
      zero: 'لا سجلات بانتظار الإرسال',
    );
    return '$_temp0';
  }

  @override
  String get syncPendingHint => 'تُرسل تلقائياً عند توفر الاتصال';

  @override
  String get syncLastTitle => 'آخر مزامنة';

  @override
  String get syncNever => 'لم تتم مزامنة بعد';

  @override
  String get syncConnectionTitle => 'الاتصال';

  @override
  String get syncOnline => 'متصل';

  @override
  String get syncOffline => 'غير متصل';

  @override
  String get syncNowButton => 'مزامنة الآن';

  @override
  String get syncStaleWarning => 'سجلات لم تُرسل منذ أكثر من 24 ساعة';

  @override
  String get syncStaleHint => 'اتصل بالإنترنت لإرسالها.';

  @override
  String get syncDone => 'تمت المزامنة.';

  @override
  String get syncRejected =>
      'تمت المزامنة، لكن رفض الخادم بعض السجلات. بقيت محفوظة على الجهاز.';

  @override
  String get syncErrorOffline => 'لا يوجد اتصال. سجلاتك محفوظة وستُرسل لاحقاً.';

  @override
  String get syncErrorServer => 'تعذرت المزامنة. سجلاتك محفوظة وسنحاول لاحقاً.';

  @override
  String get syncErrorOtherSchool =>
      'على هذا الجهاز سجلات غير مرسلة لمدرسة أخرى. أرسلها أولاً.';

  @override
  String get syncWebNotice => 'على الويب تُحفظ السجلات على الخادم مباشرة.';

  @override
  String get loginSubtitle => 'الدخول للمعلم والمدير والإدارة';

  @override
  String get phoneLabel => 'رقم الهاتف';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get newPasswordLabel => 'كلمة المرور الجديدة';

  @override
  String get confirmPasswordLabel => 'تأكيد كلمة المرور';

  @override
  String get loginButton => 'دخول';

  @override
  String get guardianEntryButton => 'أنا ولي أمر ولدي كود ربط';

  @override
  String get teacherSetupButton => 'معلم جديد أو نسيت كلمة المرور؟';

  @override
  String get guardianLinkTitle => 'ربط ولي الأمر';

  @override
  String get guardianLinkHint => 'أدخل كود الربط الذي استلمته من المدرسة';

  @override
  String get setupCodeTitle => 'تفعيل حساب المعلم';

  @override
  String get setupCodeHint => 'أدخل كود التفعيل الذي أعطاك إياه مدير المدرسة';

  @override
  String get linkCodeLabel => 'كود الربط';

  @override
  String get setupCodeLabel => 'كود التفعيل';

  @override
  String get fullNameLabel => 'الاسم الكامل';

  @override
  String get linkButton => 'ربط الحساب';

  @override
  String get activateButton => 'تفعيل الحساب';

  @override
  String get backToLoginButton => 'العودة إلى تسجيل الدخول';

  @override
  String get fieldRequired => 'هذا الحقل مطلوب';

  @override
  String get passwordTooShort => '8 أحرف على الأقل';

  @override
  String get passwordMismatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get authInvalidCredentials => 'رقم الهاتف أو كلمة المرور غير صحيحة.';

  @override
  String get authThrottled => 'محاولات كثيرة. حاول مرة أخرى بعد 15 دقيقة.';

  @override
  String get authInvalidCode =>
      'الكود غير صحيح أو منتهي، أو لا يطابق رقم الهاتف.';

  @override
  String get authOffline => 'تعذر الاتصال بالخادم. تحقق من الإنترنت.';

  @override
  String get authUpdateRequired => 'حدّث التطبيق للمتابعة.';

  @override
  String get authServerError => 'حدث خطأ. حاول مرة أخرى.';

  @override
  String get authOtherUserPending =>
      'على هذا الجهاز سجلات غير مرسلة لمستخدم آخر. سجّل الدخول بحسابه أولاً لإرسالها.';

  @override
  String get sessionExpired =>
      'انتهت الجلسة. سجّل الدخول من جديد، وسجلاتك محفوظة.';

  @override
  String get rolePickerTitle => 'بأي صفة تدخل؟';

  @override
  String get roleTeacher => 'معلم';

  @override
  String get roleGuardian => 'ولي أمر';

  @override
  String get roleSchoolAdmin => 'مدير مدرسة';

  @override
  String get roleSupervisor => 'مشرف';

  @override
  String get roleStudent => 'طالب';

  @override
  String get pinSetupTitle => 'أنشئ رمز قفل من 4 أرقام';

  @override
  String get pinSetupHint => 'يحمي بيانات الطلاب على هذا الجهاز';

  @override
  String get pinConfirmTitle => 'أعد إدخال الرمز للتأكيد';

  @override
  String get pinMismatch => 'الرمزان غير متطابقين. حاول من جديد.';

  @override
  String get pinLockTitle => 'أدخل رمز القفل';

  @override
  String get pinWrong => 'الرمز غير صحيح.';

  @override
  String get pinDelete => 'مسح';

  @override
  String get usePasswordButton => 'الدخول بكلمة المرور';

  @override
  String get webRedirectTitle => 'استعمل التطبيق';

  @override
  String get webRedirectMessage =>
      'حساب المعلم وولي الأمر يعمل من تطبيق الجوال.';

  @override
  String get noSchoolMessage => 'لا توجد مدرسة مرتبطة بحسابك بعد.';

  @override
  String get signOutButton => 'تسجيل الخروج';

  @override
  String get signOutConfirmTitle => 'سجلات لم تُرسل';

  @override
  String signOutConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سجلاً لم يُرسل',
      few: '$count سجلات لم تُرسل',
      two: 'سجلان لم يُرسلا',
      one: 'سجل واحد لم يُرسل',
    );
    return 'لديك $_temp0. تسجيل الخروج الآن يمسحها نهائياً.';
  }

  @override
  String get signOutAndDiscardButton => 'امسح وسجّل الخروج';

  @override
  String get cancelButton => 'إلغاء';
}
