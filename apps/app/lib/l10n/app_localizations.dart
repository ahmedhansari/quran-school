import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'المدرسة القرآنية'**
  String get appTitle;

  /// No description provided for @hijriDateLabel.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ الهجري'**
  String get hijriDateLabel;

  /// No description provided for @gregorianDateLabel.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ الميلادي'**
  String get gregorianDateLabel;

  /// No description provided for @hijriApproximateLabel.
  ///
  /// In ar, this message translates to:
  /// **'تقريبي (أم القرى)'**
  String get hijriApproximateLabel;

  /// No description provided for @hijriOfficialLabel.
  ///
  /// In ar, this message translates to:
  /// **'معتمد (الأوقاف الليبية)'**
  String get hijriOfficialLabel;

  /// No description provided for @hijriMonthStartsAdminTitle.
  ///
  /// In ar, this message translates to:
  /// **'إدارة بدايات الأشهر الهجرية'**
  String get hijriMonthStartsAdminTitle;

  /// No description provided for @hijriYearLabel.
  ///
  /// In ar, this message translates to:
  /// **'السنة الهجرية'**
  String get hijriYearLabel;

  /// No description provided for @hijriMonthLabel.
  ///
  /// In ar, this message translates to:
  /// **'الشهر الهجري'**
  String get hijriMonthLabel;

  /// No description provided for @gregorianStartDateLabel.
  ///
  /// In ar, this message translates to:
  /// **'بداية الشهر ميلادياً'**
  String get gregorianStartDateLabel;

  /// No description provided for @saveButton.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get saveButton;

  /// No description provided for @addMonthStartButton.
  ///
  /// In ar, this message translates to:
  /// **'إضافة بداية شهر'**
  String get addMonthStartButton;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In ar, this message translates to:
  /// **'حدّث التطبيق'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredMessage.
  ///
  /// In ar, this message translates to:
  /// **'هذا الإصدار من التطبيق لم يعد مدعوماً. يرجى التحديث إلى أحدث إصدار للمتابعة.'**
  String get updateRequiredMessage;

  /// No description provided for @updateRequiredRetryButton.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get updateRequiredRetryButton;

  /// No description provided for @syncTitle.
  ///
  /// In ar, this message translates to:
  /// **'المزامنة'**
  String get syncTitle;

  /// No description provided for @syncPending.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا سجلات بانتظار الإرسال} =1{سجل واحد غير مرسل} =2{سجلان غير مرسلين} few{{count} سجلات غير مرسلة} many{{count} سجلاً غير مرسل} other{{count} سجل غير مرسل}}'**
  String syncPending(int count);

  /// No description provided for @syncPendingHint.
  ///
  /// In ar, this message translates to:
  /// **'تُرسل تلقائياً عند توفر الاتصال'**
  String get syncPendingHint;

  /// No description provided for @syncLastTitle.
  ///
  /// In ar, this message translates to:
  /// **'آخر مزامنة'**
  String get syncLastTitle;

  /// No description provided for @syncNever.
  ///
  /// In ar, this message translates to:
  /// **'لم تتم مزامنة بعد'**
  String get syncNever;

  /// No description provided for @syncConnectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاتصال'**
  String get syncConnectionTitle;

  /// No description provided for @syncOnline.
  ///
  /// In ar, this message translates to:
  /// **'متصل'**
  String get syncOnline;

  /// No description provided for @syncOffline.
  ///
  /// In ar, this message translates to:
  /// **'غير متصل'**
  String get syncOffline;

  /// No description provided for @syncNowButton.
  ///
  /// In ar, this message translates to:
  /// **'مزامنة الآن'**
  String get syncNowButton;

  /// No description provided for @syncStaleWarning.
  ///
  /// In ar, this message translates to:
  /// **'سجلات لم تُرسل منذ أكثر من 24 ساعة'**
  String get syncStaleWarning;

  /// No description provided for @syncStaleHint.
  ///
  /// In ar, this message translates to:
  /// **'اتصل بالإنترنت لإرسالها.'**
  String get syncStaleHint;

  /// No description provided for @syncDone.
  ///
  /// In ar, this message translates to:
  /// **'تمت المزامنة.'**
  String get syncDone;

  /// No description provided for @syncRejected.
  ///
  /// In ar, this message translates to:
  /// **'تمت المزامنة، لكن رفض الخادم بعض السجلات. بقيت محفوظة على الجهاز.'**
  String get syncRejected;

  /// No description provided for @syncErrorOffline.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال. سجلاتك محفوظة وستُرسل لاحقاً.'**
  String get syncErrorOffline;

  /// No description provided for @syncErrorServer.
  ///
  /// In ar, this message translates to:
  /// **'تعذرت المزامنة. سجلاتك محفوظة وسنحاول لاحقاً.'**
  String get syncErrorServer;

  /// No description provided for @syncErrorOtherSchool.
  ///
  /// In ar, this message translates to:
  /// **'على هذا الجهاز سجلات غير مرسلة لمدرسة أخرى. أرسلها أولاً.'**
  String get syncErrorOtherSchool;

  /// No description provided for @syncWebNotice.
  ///
  /// In ar, this message translates to:
  /// **'على الويب تُحفظ السجلات على الخادم مباشرة.'**
  String get syncWebNotice;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
