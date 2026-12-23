// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'المدرسة القرآنية';

  @override
  String get hijriDateLabel => 'التاريخ الهجري';

  @override
  String get gregorianDateLabel => 'التاريخ الميلادي';

  @override
  String get hijriApproximateLabel => 'تقريبي (أم القرى)';

  @override
  String get hijriOfficialLabel => 'معتمد (الأوقاف الليبية)';

  @override
  String get hijriMonthStartsAdminTitle => 'إدارة بدايات الأشهر الهجرية';

  @override
  String get hijriYearLabel => 'السنة الهجرية';

  @override
  String get hijriMonthLabel => 'الشهر الهجري';

  @override
  String get gregorianStartDateLabel => 'بداية الشهر ميلادياً';

  @override
  String get saveButton => 'حفظ';

  @override
  String get addMonthStartButton => 'إضافة بداية شهر';

  @override
  String get updateRequiredTitle => 'حدّث التطبيق';

  @override
  String get updateRequiredMessage =>
      'هذا الإصدار من التطبيق لم يعد مدعوماً. يرجى التحديث إلى أحدث إصدار للمتابعة.';

  @override
  String get updateRequiredRetryButton => 'إعادة المحاولة';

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
}
