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
}
