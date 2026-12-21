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
}
