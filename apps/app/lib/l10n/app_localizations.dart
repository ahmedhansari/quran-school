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

  /// No description provided for @loginSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'الدخول للمعلم والمدير والإدارة'**
  String get loginSubtitle;

  /// No description provided for @phoneLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف'**
  String get phoneLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get passwordLabel;

  /// No description provided for @newPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الجديدة'**
  String get newPasswordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد كلمة المرور'**
  String get confirmPasswordLabel;

  /// No description provided for @loginButton.
  ///
  /// In ar, this message translates to:
  /// **'دخول'**
  String get loginButton;

  /// No description provided for @guardianEntryButton.
  ///
  /// In ar, this message translates to:
  /// **'أنا ولي أمر ولدي كود ربط'**
  String get guardianEntryButton;

  /// No description provided for @teacherSetupButton.
  ///
  /// In ar, this message translates to:
  /// **'لدي كود تفعيل، أو نسيت كلمة المرور'**
  String get teacherSetupButton;

  /// No description provided for @guardianLinkTitle.
  ///
  /// In ar, this message translates to:
  /// **'ربط ولي الأمر'**
  String get guardianLinkTitle;

  /// No description provided for @guardianLinkHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كود الربط الذي استلمته من المدرسة'**
  String get guardianLinkHint;

  /// No description provided for @setupCodeTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل حساب المعلم أو ولي الأمر'**
  String get setupCodeTitle;

  /// No description provided for @setupCodeHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كود التفعيل الذي أعطاك إياه مدير المدرسة'**
  String get setupCodeHint;

  /// No description provided for @linkCodeLabel.
  ///
  /// In ar, this message translates to:
  /// **'كود الربط'**
  String get linkCodeLabel;

  /// No description provided for @scanQrButton.
  ///
  /// In ar, this message translates to:
  /// **'مسح رمز QR'**
  String get scanQrButton;

  /// No description provided for @scanQrTitle.
  ///
  /// In ar, this message translates to:
  /// **'وجّه الكاميرا نحو رمز QR'**
  String get scanQrTitle;

  /// No description provided for @scanQrCameraError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تشغيل الكاميرا. اسمح للتطبيق باستخدامها، أو اكتب الكود يدوياً.'**
  String get scanQrCameraError;

  /// No description provided for @setupCodeLabel.
  ///
  /// In ar, this message translates to:
  /// **'كود التفعيل'**
  String get setupCodeLabel;

  /// No description provided for @fullNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الكامل'**
  String get fullNameLabel;

  /// No description provided for @linkButton.
  ///
  /// In ar, this message translates to:
  /// **'ربط الحساب'**
  String get linkButton;

  /// No description provided for @activateButton.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل الحساب'**
  String get activateButton;

  /// No description provided for @backToLoginButton.
  ///
  /// In ar, this message translates to:
  /// **'العودة إلى تسجيل الدخول'**
  String get backToLoginButton;

  /// No description provided for @fieldRequired.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحقل مطلوب'**
  String get fieldRequired;

  /// No description provided for @passwordTooShort.
  ///
  /// In ar, this message translates to:
  /// **'8 أحرف على الأقل'**
  String get passwordTooShort;

  /// No description provided for @passwordMismatch.
  ///
  /// In ar, this message translates to:
  /// **'كلمتا المرور غير متطابقتين'**
  String get passwordMismatch;

  /// No description provided for @authInvalidCredentials.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف أو كلمة المرور غير صحيحة.'**
  String get authInvalidCredentials;

  /// No description provided for @authThrottled.
  ///
  /// In ar, this message translates to:
  /// **'محاولات كثيرة. حاول مرة أخرى بعد 15 دقيقة.'**
  String get authThrottled;

  /// No description provided for @authInvalidCode.
  ///
  /// In ar, this message translates to:
  /// **'الكود غير صحيح أو منتهي، أو لا يطابق رقم الهاتف.'**
  String get authInvalidCode;

  /// No description provided for @authOffline.
  ///
  /// In ar, this message translates to:
  /// **'تعذر الاتصال بالخادم. تحقق من الإنترنت.'**
  String get authOffline;

  /// No description provided for @authUpdateRequired.
  ///
  /// In ar, this message translates to:
  /// **'حدّث التطبيق للمتابعة.'**
  String get authUpdateRequired;

  /// No description provided for @authServerError.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ. حاول مرة أخرى.'**
  String get authServerError;

  /// No description provided for @authOtherUserPending.
  ///
  /// In ar, this message translates to:
  /// **'على هذا الجهاز سجلات غير مرسلة لمستخدم آخر. سجّل الدخول بحسابه أولاً لإرسالها.'**
  String get authOtherUserPending;

  /// No description provided for @sessionExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهت الجلسة. سجّل الدخول من جديد، وسجلاتك محفوظة.'**
  String get sessionExpired;

  /// No description provided for @rolePickerTitle.
  ///
  /// In ar, this message translates to:
  /// **'بأي صفة تدخل؟'**
  String get rolePickerTitle;

  /// No description provided for @roleTeacher.
  ///
  /// In ar, this message translates to:
  /// **'معلم'**
  String get roleTeacher;

  /// No description provided for @roleGuardian.
  ///
  /// In ar, this message translates to:
  /// **'ولي أمر'**
  String get roleGuardian;

  /// No description provided for @roleSchoolAdmin.
  ///
  /// In ar, this message translates to:
  /// **'مدير مدرسة'**
  String get roleSchoolAdmin;

  /// No description provided for @roleSupervisor.
  ///
  /// In ar, this message translates to:
  /// **'مشرف'**
  String get roleSupervisor;

  /// No description provided for @roleStudent.
  ///
  /// In ar, this message translates to:
  /// **'طالب'**
  String get roleStudent;

  /// No description provided for @pinSetupTitle.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ رمز قفل من 4 أرقام'**
  String get pinSetupTitle;

  /// No description provided for @pinSetupHint.
  ///
  /// In ar, this message translates to:
  /// **'يحمي بيانات الطلاب على هذا الجهاز'**
  String get pinSetupHint;

  /// No description provided for @pinConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'أعد إدخال الرمز للتأكيد'**
  String get pinConfirmTitle;

  /// No description provided for @pinMismatch.
  ///
  /// In ar, this message translates to:
  /// **'الرمزان غير متطابقين. حاول من جديد.'**
  String get pinMismatch;

  /// No description provided for @pinLockTitle.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رمز القفل'**
  String get pinLockTitle;

  /// No description provided for @pinWrong.
  ///
  /// In ar, this message translates to:
  /// **'الرمز غير صحيح.'**
  String get pinWrong;

  /// No description provided for @pinDelete.
  ///
  /// In ar, this message translates to:
  /// **'مسح'**
  String get pinDelete;

  /// No description provided for @usePasswordButton.
  ///
  /// In ar, this message translates to:
  /// **'الدخول بكلمة المرور'**
  String get usePasswordButton;

  /// No description provided for @webRedirectTitle.
  ///
  /// In ar, this message translates to:
  /// **'استعمل التطبيق'**
  String get webRedirectTitle;

  /// No description provided for @webRedirectMessage.
  ///
  /// In ar, this message translates to:
  /// **'حساب المعلم وولي الأمر يعمل من تطبيق الجوال.'**
  String get webRedirectMessage;

  /// No description provided for @noSchoolMessage.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مدرسة مرتبطة بحسابك بعد.'**
  String get noSchoolMessage;

  /// No description provided for @signOutButton.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get signOutButton;

  /// No description provided for @signOutConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجلات لم تُرسل'**
  String get signOutConfirmTitle;

  /// No description provided for @signOutConfirmMessage.
  ///
  /// In ar, this message translates to:
  /// **'لديك {count, plural, =1{سجل واحد لم يُرسل} =2{سجلان لم يُرسلا} few{{count} سجلات لم تُرسل} other{{count} سجلاً لم يُرسل}}. تسجيل الخروج الآن يمسحها نهائياً.'**
  String signOutConfirmMessage(int count);

  /// No description provided for @signOutAndDiscardButton.
  ///
  /// In ar, this message translates to:
  /// **'امسح وسجّل الخروج'**
  String get signOutAndDiscardButton;

  /// No description provided for @cancelButton.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancelButton;

  /// No description provided for @myHalaqatTitle.
  ///
  /// In ar, this message translates to:
  /// **'حلقاتي'**
  String get myHalaqatTitle;

  /// No description provided for @noHalaqat.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد حلقات على هذا الجهاز بعد. اتصل بالإنترنت ثم زامن.'**
  String get noHalaqat;

  /// No description provided for @noStudents.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد طلاب في هذه الحلقة.'**
  String get noStudents;

  /// No description provided for @suggestedRange.
  ///
  /// In ar, this message translates to:
  /// **'المقترح: {range}'**
  String suggestedRange(String range);

  /// No description provided for @recitedRange.
  ///
  /// In ar, this message translates to:
  /// **'سُمّع: {range} · التقدير {grade}'**
  String recitedRange(String range, int grade);

  /// No description provided for @noPlan.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد خطة'**
  String get noPlan;

  /// No description provided for @noSuggestion.
  ///
  /// In ar, this message translates to:
  /// **'حدد النطاق'**
  String get noSuggestion;

  /// No description provided for @typeNew.
  ///
  /// In ar, this message translates to:
  /// **'حفظ جديد'**
  String get typeNew;

  /// No description provided for @typeMinor.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة صغرى'**
  String get typeMinor;

  /// No description provided for @typeMajor.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة كبرى'**
  String get typeMajor;

  /// No description provided for @editRange.
  ///
  /// In ar, this message translates to:
  /// **'تعديل النطاق'**
  String get editRange;

  /// No description provided for @fromLabel.
  ///
  /// In ar, this message translates to:
  /// **'من'**
  String get fromLabel;

  /// No description provided for @toLabel.
  ///
  /// In ar, this message translates to:
  /// **'إلى'**
  String get toLabel;

  /// No description provided for @surahLabel.
  ///
  /// In ar, this message translates to:
  /// **'السورة'**
  String get surahLabel;

  /// No description provided for @ayahLabel.
  ///
  /// In ar, this message translates to:
  /// **'الآية'**
  String get ayahLabel;

  /// No description provided for @invalidRange.
  ///
  /// In ar, this message translates to:
  /// **'النطاق غير صحيح'**
  String get invalidRange;

  /// No description provided for @confirmButton.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirmButton;

  /// No description provided for @pageNumber.
  ///
  /// In ar, this message translates to:
  /// **'صفحة {page}'**
  String pageNumber(int page);

  /// No description provided for @pageSpan.
  ///
  /// In ar, this message translates to:
  /// **'الصفحات {first}–{last}'**
  String pageSpan(int first, int last);

  /// No description provided for @errorTagsLabel.
  ///
  /// In ar, this message translates to:
  /// **'وسوم الأخطاء (اختياري)'**
  String get errorTagsLabel;

  /// No description provided for @tagHifz.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get tagHifz;

  /// No description provided for @tagTajweed.
  ///
  /// In ar, this message translates to:
  /// **'تجويد'**
  String get tagTajweed;

  /// No description provided for @tagTashkeel.
  ///
  /// In ar, this message translates to:
  /// **'تشكيل'**
  String get tagTashkeel;

  /// No description provided for @tagHesitation.
  ///
  /// In ar, this message translates to:
  /// **'تردد'**
  String get tagHesitation;

  /// No description provided for @gradeLabel.
  ///
  /// In ar, this message translates to:
  /// **'التقدير (اللمسة تحفظ)'**
  String get gradeLabel;

  /// No description provided for @todayRecitations.
  ///
  /// In ar, this message translates to:
  /// **'تسميع اليوم'**
  String get todayRecitations;

  /// No description provided for @correctionTitle.
  ///
  /// In ar, this message translates to:
  /// **'تصحيح تسميع'**
  String get correctionTitle;

  /// No description provided for @editButton.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get editButton;

  /// No description provided for @recitationSaved.
  ///
  /// In ar, this message translates to:
  /// **'حُفظ تسميع {name}، بانتظار المزامنة'**
  String recitationSaved(String name);

  /// No description provided for @mushafMissing.
  ///
  /// In ar, this message translates to:
  /// **'بيانات المصحف لم تُنزَّل بعد. اتصل بالإنترنت ثم زامن.'**
  String get mushafMissing;

  /// No description provided for @planButton.
  ///
  /// In ar, this message translates to:
  /// **'خطة الحفظ'**
  String get planButton;

  /// No description provided for @planTitle.
  ///
  /// In ar, this message translates to:
  /// **'خطة الحفظ'**
  String get planTitle;

  /// No description provided for @planDirection.
  ///
  /// In ar, this message translates to:
  /// **'الاتجاه'**
  String get planDirection;

  /// No description provided for @planForward.
  ///
  /// In ar, this message translates to:
  /// **'من البقرة'**
  String get planForward;

  /// No description provided for @planBackward.
  ///
  /// In ar, this message translates to:
  /// **'من الناس'**
  String get planBackward;

  /// No description provided for @planStart.
  ///
  /// In ar, this message translates to:
  /// **'موضع البداية'**
  String get planStart;

  /// No description provided for @planDailyNew.
  ///
  /// In ar, this message translates to:
  /// **'مقدار الحفظ اليومي'**
  String get planDailyNew;

  /// No description provided for @planUnitAyahs.
  ///
  /// In ar, this message translates to:
  /// **'آيات'**
  String get planUnitAyahs;

  /// No description provided for @planUnitLines.
  ///
  /// In ar, this message translates to:
  /// **'أسطر'**
  String get planUnitLines;

  /// No description provided for @planUnitThumns.
  ///
  /// In ar, this message translates to:
  /// **'أثمان'**
  String get planUnitThumns;

  /// No description provided for @planMinor.
  ///
  /// In ar, this message translates to:
  /// **'المراجعة الصغرى (صفحات)'**
  String get planMinor;

  /// No description provided for @planMajor.
  ///
  /// In ar, this message translates to:
  /// **'المراجعة الكبرى (أحزاب)'**
  String get planMajor;

  /// No description provided for @planMajorInvalid.
  ///
  /// In ar, this message translates to:
  /// **'من نصف حزب فأكثر، أو 0 لإيقافها'**
  String get planMajorInvalid;

  /// No description provided for @planSaved.
  ///
  /// In ar, this message translates to:
  /// **'حُفظت الخطة.'**
  String get planSaved;

  /// No description provided for @planOffline.
  ///
  /// In ar, this message translates to:
  /// **'حفظ الخطة يحتاج اتصالاً بالإنترنت.'**
  String get planOffline;

  /// No description provided for @planFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حفظ الخطة.'**
  String get planFailed;

  /// No description provided for @invalidValue.
  ///
  /// In ar, this message translates to:
  /// **'قيمة غير صحيحة'**
  String get invalidValue;

  /// No description provided for @attendanceTitle.
  ///
  /// In ar, this message translates to:
  /// **'الحضور'**
  String get attendanceTitle;

  /// No description provided for @attendancePresent.
  ///
  /// In ar, this message translates to:
  /// **'حاضر'**
  String get attendancePresent;

  /// No description provided for @attendanceAbsent.
  ///
  /// In ar, this message translates to:
  /// **'غائب'**
  String get attendanceAbsent;

  /// No description provided for @attendanceLate.
  ///
  /// In ar, this message translates to:
  /// **'متأخر'**
  String get attendanceLate;

  /// No description provided for @attendanceExcused.
  ///
  /// In ar, this message translates to:
  /// **'مستأذن'**
  String get attendanceExcused;

  /// No description provided for @attendanceSummary.
  ///
  /// In ar, this message translates to:
  /// **'حاضر {present} · غائب {absent} · متأخر {late} · مستأذن {excused}'**
  String attendanceSummary(int present, int absent, int late, int excused);

  /// No description provided for @allPresent.
  ///
  /// In ar, this message translates to:
  /// **'الكل حاضر'**
  String get allPresent;

  /// No description provided for @sessionFirst.
  ///
  /// In ar, this message translates to:
  /// **'الأولى'**
  String get sessionFirst;

  /// No description provided for @sessionSecond.
  ///
  /// In ar, this message translates to:
  /// **'الثانية'**
  String get sessionSecond;

  /// No description provided for @attendanceSaved.
  ///
  /// In ar, this message translates to:
  /// **'حُفظ الحضور.'**
  String get attendanceSaved;

  /// No description provided for @myChildrenTitle.
  ///
  /// In ar, this message translates to:
  /// **'أبنائي'**
  String get myChildrenTitle;

  /// No description provided for @noChildren.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد طلاب مرتبطون بحسابك.'**
  String get noChildren;

  /// No description provided for @guardianDisabled.
  ///
  /// In ar, this message translates to:
  /// **'خدمة ولي الأمر غير مفعلة في مدرستك بعد.'**
  String get guardianDisabled;

  /// No description provided for @loadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل البيانات.'**
  String get loadFailed;

  /// No description provided for @retryButton.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retryButton;

  /// No description provided for @timelineTab.
  ///
  /// In ar, this message translates to:
  /// **'السجل'**
  String get timelineTab;

  /// No description provided for @progressTab.
  ///
  /// In ar, this message translates to:
  /// **'التقدم'**
  String get progressTab;

  /// No description provided for @noRecords.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد سجلات بعد.'**
  String get noRecords;

  /// No description provided for @recitationLine.
  ///
  /// In ar, this message translates to:
  /// **'{type}: {range}'**
  String recitationLine(String type, String range);

  /// No description provided for @gradeValue.
  ///
  /// In ar, this message translates to:
  /// **'التقدير {grade}'**
  String gradeValue(int grade);

  /// No description provided for @memorizedPages.
  ///
  /// In ar, this message translates to:
  /// **'المحفوظ: {pages} صفحة'**
  String memorizedPages(String pages);

  /// No description provided for @solidPages.
  ///
  /// In ar, this message translates to:
  /// **'الثابت: {pages} صفحة'**
  String solidPages(String pages);

  /// No description provided for @juzApprox.
  ///
  /// In ar, this message translates to:
  /// **'نحو {juz} جزء'**
  String juzApprox(String juz);

  /// No description provided for @solidExplain.
  ///
  /// In ar, this message translates to:
  /// **'الثابت هو ما نالت آخر مراجعة له 4 أو 5.'**
  String get solidExplain;

  /// No description provided for @notificationsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get notificationsTitle;

  /// No description provided for @noNotifications.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إشعارات.'**
  String get noNotifications;

  /// No description provided for @absenceNotice.
  ///
  /// In ar, this message translates to:
  /// **'غاب {name} يوم {date}'**
  String absenceNotice(String name, String date);

  /// No description provided for @summaryNotice.
  ///
  /// In ar, this message translates to:
  /// **'ملخص {name}: حضر {present}، غاب {absent}، وعدد التسميعات {recitations}'**
  String summaryNotice(String name, int present, int absent, int recitations);

  /// No description provided for @frequencyTitle.
  ///
  /// In ar, this message translates to:
  /// **'ملخص الأبناء'**
  String get frequencyTitle;

  /// No description provided for @frequencyDaily.
  ///
  /// In ar, this message translates to:
  /// **'يومي'**
  String get frequencyDaily;

  /// No description provided for @frequencyWeekly.
  ///
  /// In ar, this message translates to:
  /// **'أسبوعي'**
  String get frequencyWeekly;

  /// No description provided for @frequencyOff.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف'**
  String get frequencyOff;

  /// No description provided for @saveFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر الحفظ. تحقق من الإنترنت.'**
  String get saveFailed;

  /// No description provided for @dashboardTitle.
  ///
  /// In ar, this message translates to:
  /// **'لوحة المدرسة'**
  String get dashboardTitle;

  /// No description provided for @range7.
  ///
  /// In ar, this message translates to:
  /// **'7 أيام'**
  String get range7;

  /// No description provided for @range30.
  ///
  /// In ar, this message translates to:
  /// **'30 يوماً'**
  String get range30;

  /// No description provided for @solidTotal.
  ///
  /// In ar, this message translates to:
  /// **'الحفظ الثابت (صفحات)'**
  String get solidTotal;

  /// No description provided for @newPagesTotal.
  ///
  /// In ar, this message translates to:
  /// **'الحفظ الجديد (صفحات)'**
  String get newPagesTotal;

  /// No description provided for @attendanceRate.
  ///
  /// In ar, this message translates to:
  /// **'نسبة الحضور'**
  String get attendanceRate;

  /// No description provided for @reviewSuccess.
  ///
  /// In ar, this message translates to:
  /// **'المراجعة الناجحة'**
  String get reviewSuccess;

  /// No description provided for @strugglingCount.
  ///
  /// In ar, this message translates to:
  /// **'المتعثرون'**
  String get strugglingCount;

  /// No description provided for @strugglingTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلاب يحتاجون متابعة'**
  String get strugglingTitle;

  /// No description provided for @halaqatTitle.
  ///
  /// In ar, this message translates to:
  /// **'الحلقات'**
  String get halaqatTitle;

  /// No description provided for @halaqaLine.
  ///
  /// In ar, this message translates to:
  /// **'حضور {attendance} · جديد {newPages} · ثابت {solid}'**
  String halaqaLine(String attendance, String newPages, String solid);

  /// No description provided for @attendanceCurve.
  ///
  /// In ar, this message translates to:
  /// **'الحضور يوماً بيوم'**
  String get attendanceCurve;

  /// No description provided for @reasonLowGrades.
  ///
  /// In ar, this message translates to:
  /// **'تقديرات ضعيفة متتالية'**
  String get reasonLowGrades;

  /// No description provided for @reasonAbsence.
  ///
  /// In ar, this message translates to:
  /// **'غياب متكرر'**
  String get reasonAbsence;

  /// No description provided for @cachedNumbers.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال. أرقام محفوظة بتاريخ {date}'**
  String cachedNumbers(String date);

  /// No description provided for @studentReport.
  ///
  /// In ar, this message translates to:
  /// **'تقرير الطالب'**
  String get studentReport;

  /// No description provided for @reportTitle.
  ///
  /// In ar, this message translates to:
  /// **'تقرير الطالب: {name}'**
  String reportTitle(String name);

  /// No description provided for @reportPeriod.
  ///
  /// In ar, this message translates to:
  /// **'الفترة من {from} إلى {to}'**
  String reportPeriod(String from, String to);

  /// No description provided for @reportDate.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get reportDate;

  /// No description provided for @reportType.
  ///
  /// In ar, this message translates to:
  /// **'النوع'**
  String get reportType;

  /// No description provided for @reportRange.
  ///
  /// In ar, this message translates to:
  /// **'المقطع'**
  String get reportRange;

  /// No description provided for @reportGrade.
  ///
  /// In ar, this message translates to:
  /// **'التقدير'**
  String get reportGrade;

  /// No description provided for @syncErrorDisabled.
  ///
  /// In ar, this message translates to:
  /// **'لم يُفعَّل السجل اليومي لمدرستك بعد. سجلاتك محفوظة على الجهاز.'**
  String get syncErrorDisabled;

  /// No description provided for @staleBanner.
  ///
  /// In ar, this message translates to:
  /// **'سجلات غير مرسلة منذ أكثر من 24 ساعة: {count}. اضغط للمزامنة.'**
  String staleBanner(int count);

  /// No description provided for @adminTitle.
  ///
  /// In ar, this message translates to:
  /// **'إدارة المدرسة'**
  String get adminTitle;

  /// No description provided for @studentsTab.
  ///
  /// In ar, this message translates to:
  /// **'الطلاب'**
  String get studentsTab;

  /// No description provided for @halaqatTab.
  ///
  /// In ar, this message translates to:
  /// **'الحلقات'**
  String get halaqatTab;

  /// No description provided for @staffTab.
  ///
  /// In ar, this message translates to:
  /// **'المعلمون'**
  String get staffTab;

  /// No description provided for @addButton.
  ///
  /// In ar, this message translates to:
  /// **'إضافة'**
  String get addButton;

  /// No description provided for @editAction.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get editAction;

  /// No description provided for @searchStudents.
  ///
  /// In ar, this message translates to:
  /// **'ابحث باسم الطالب'**
  String get searchStudents;

  /// No description provided for @noItems.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد شيء بعد'**
  String get noItems;

  /// No description provided for @prevPage.
  ///
  /// In ar, this message translates to:
  /// **'السابق'**
  String get prevPage;

  /// No description provided for @nextPage.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get nextPage;

  /// No description provided for @requiredField.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحقل مطلوب'**
  String get requiredField;

  /// No description provided for @genderLabel.
  ///
  /// In ar, this message translates to:
  /// **'الجنس'**
  String get genderLabel;

  /// No description provided for @genderMale.
  ///
  /// In ar, this message translates to:
  /// **'ذكر'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In ar, this message translates to:
  /// **'أنثى'**
  String get genderFemale;

  /// No description provided for @statusLabel.
  ///
  /// In ar, this message translates to:
  /// **'الحالة'**
  String get statusLabel;

  /// No description provided for @statusActive.
  ///
  /// In ar, this message translates to:
  /// **'نشط'**
  String get statusActive;

  /// No description provided for @statusGraduated.
  ///
  /// In ar, this message translates to:
  /// **'متخرج'**
  String get statusGraduated;

  /// No description provided for @statusTransferred.
  ///
  /// In ar, this message translates to:
  /// **'منقول'**
  String get statusTransferred;

  /// No description provided for @statusLeft.
  ///
  /// In ar, this message translates to:
  /// **'منقطع'**
  String get statusLeft;

  /// No description provided for @statusSuspended.
  ///
  /// In ar, this message translates to:
  /// **'موقوفة'**
  String get statusSuspended;

  /// No description provided for @enrollAction.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل في حلقة'**
  String get enrollAction;

  /// No description provided for @unenrollAction.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء التسجيل في الحلقة'**
  String get unenrollAction;

  /// No description provided for @unenrollConfirm.
  ///
  /// In ar, this message translates to:
  /// **'سينتهي تسجيل الطالب في حلقته الحالية، ويبقى سجله السابق محفوظا.'**
  String get unenrollConfirm;

  /// No description provided for @guardianCodeAction.
  ///
  /// In ar, this message translates to:
  /// **'كود ولي الأمر'**
  String get guardianCodeAction;

  /// No description provided for @halaqaLabel.
  ///
  /// In ar, this message translates to:
  /// **'الحلقة'**
  String get halaqaLabel;

  /// No description provided for @nameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get nameLabel;

  /// No description provided for @phoneNumberLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف'**
  String get phoneNumberLabel;

  /// No description provided for @roleLabel.
  ///
  /// In ar, this message translates to:
  /// **'الدور'**
  String get roleLabel;

  /// No description provided for @roleTeacherOption.
  ///
  /// In ar, this message translates to:
  /// **'معلم'**
  String get roleTeacherOption;

  /// No description provided for @roleSupervisorOption.
  ///
  /// In ar, this message translates to:
  /// **'مشرف'**
  String get roleSupervisorOption;

  /// No description provided for @levelLabel.
  ///
  /// In ar, this message translates to:
  /// **'المستوى (اختياري)'**
  String get levelLabel;

  /// No description provided for @maxStudentsLabel.
  ///
  /// In ar, this message translates to:
  /// **'أقصى عدد للطلاب'**
  String get maxStudentsLabel;

  /// No description provided for @assignTeacherAction.
  ///
  /// In ar, this message translates to:
  /// **'تعيين معلم'**
  String get assignTeacherAction;

  /// No description provided for @teacherLabel.
  ///
  /// In ar, this message translates to:
  /// **'المعلم'**
  String get teacherLabel;

  /// No description provided for @resetCodeAction.
  ///
  /// In ar, this message translates to:
  /// **'كود تفعيل جديد'**
  String get resetCodeAction;

  /// No description provided for @devicesAction.
  ///
  /// In ar, this message translates to:
  /// **'الأجهزة'**
  String get devicesAction;

  /// No description provided for @noDevices.
  ///
  /// In ar, this message translates to:
  /// **'لم يسجل الدخول من أي جهاز'**
  String get noDevices;

  /// No description provided for @revokeAction.
  ///
  /// In ar, this message translates to:
  /// **'سحب الجهاز'**
  String get revokeAction;

  /// No description provided for @revokedLabel.
  ///
  /// In ar, this message translates to:
  /// **'مسحوب'**
  String get revokedLabel;

  /// No description provided for @revokeConfirm.
  ///
  /// In ar, this message translates to:
  /// **'سيخرج الحساب من هذا الجهاز وتمحى بياناته المحلية عند أول اتصال، ومعها أي سجلات لم ترسل بعد.'**
  String get revokeConfirm;

  /// No description provided for @codeTitle.
  ///
  /// In ar, this message translates to:
  /// **'الكود'**
  String get codeTitle;

  /// No description provided for @codeOnce.
  ///
  /// In ar, this message translates to:
  /// **'يظهر هذا الكود مرة واحدة. سلّمه لصاحبه الآن.'**
  String get codeOnce;

  /// No description provided for @noCodeExisting.
  ///
  /// In ar, this message translates to:
  /// **'هذا الرقم له حساب من قبل، ويدخل بكلمة مروره نفسها.'**
  String get noCodeExisting;

  /// No description provided for @closeButton.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get closeButton;

  /// No description provided for @doneMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم الحفظ'**
  String get doneMessage;

  /// No description provided for @importTitle.
  ///
  /// In ar, this message translates to:
  /// **'استيراد من Excel'**
  String get importTitle;

  /// No description provided for @importIntro.
  ///
  /// In ar, this message translates to:
  /// **'نزّل قالب المدرسة، واملأه، ثم ارفعه. لا يُحفظ شيء قبل أن تراجع النتيجة وتؤكدها.'**
  String get importIntro;

  /// No description provided for @downloadTemplate.
  ///
  /// In ar, this message translates to:
  /// **'تنزيل القالب'**
  String get downloadTemplate;

  /// No description provided for @pickWorkbook.
  ///
  /// In ar, this message translates to:
  /// **'اختيار الملف ورفعه'**
  String get pickWorkbook;

  /// No description provided for @importReading.
  ///
  /// In ar, this message translates to:
  /// **'جار قراءة الملف'**
  String get importReading;

  /// No description provided for @importStillReading.
  ///
  /// In ar, this message translates to:
  /// **'ما زال الملف قيد القراءة. أعد المحاولة بعد قليل.'**
  String get importStillReading;

  /// No description provided for @importSummary.
  ///
  /// In ar, this message translates to:
  /// **'الصفوف الصالحة: {students} طالب، {teachers} معلم، {guardians} ولي أمر. صفوف فيها أخطاء: {errors}.'**
  String importSummary(int students, int teachers, int guardians, int errors);

  /// No description provided for @importRowError.
  ///
  /// In ar, this message translates to:
  /// **'{sheet}، صف {row}: {message}'**
  String importRowError(String sheet, int row, String message);

  /// No description provided for @importCommit.
  ///
  /// In ar, this message translates to:
  /// **'حفظ الصفوف الصالحة'**
  String get importCommit;

  /// No description provided for @importSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم الحفظ'**
  String get importSaved;

  /// No description provided for @printCodes.
  ///
  /// In ar, this message translates to:
  /// **'طباعة أو مشاركة الأكواد'**
  String get printCodes;

  /// No description provided for @codesPdfTitle.
  ///
  /// In ar, this message translates to:
  /// **'أكواد التفعيل'**
  String get codesPdfTitle;

  /// No description provided for @codesPdfHint.
  ///
  /// In ar, this message translates to:
  /// **'في شاشة الدخول اختر «لدي كود تفعيل»، ثم أدخل رقم هاتفك والكود. الكود صالح لمدة 7 أيام.'**
  String get codesPdfHint;

  /// No description provided for @importErrorMessage.
  ///
  /// In ar, this message translates to:
  /// **'{code, select, MISSING_NAME{اسم الطالب مطلوب} INVALID_GENDER{الجنس يجب أن يكون ذكر أو أنثى} INVALID_DATE{التاريخ غير صحيح} UNKNOWN_HALAQA{الحلقة غير موجودة في المدرسة} HALAQA_FULL{الحلقة بلغت أقصى عدد} MISSING_GUARDIAN_NAME{اسم ولي الأمر مطلوب مع رقمه} INVALID_PHONE{رقم الهاتف غير صحيح} INVALID_RELATION{الصلة يجب أن تكون أب أو أم أو آخر} DUPLICATE_IN_FILE{هذا الطالب مكرر في الملف} MISSING_PHONE{رقم الهاتف مطلوب} NOT_A_WORKBOOK{الملف ليس ملف Excel} MISSING_SHEET{ورقة الطلاب غير موجودة، استعمل القالب} MISSING_COLUMN{عمود مطلوب غير موجود، استعمل القالب} TOO_MANY_ROWS{الملف أكبر من المسموح} other{تعذرت قراءة هذا الصف}}'**
  String importErrorMessage(String code);

  /// No description provided for @adminError.
  ///
  /// In ar, this message translates to:
  /// **'{code, select, OFFLINE{لا يوجد اتصال. الإدارة تحتاج إلى الإنترنت.} VALIDATION_FAILED{تأكد من البيانات، خاصة رقم الهاتف} ALREADY_MEMBER{هذا الرقم مضاف بهذا الدور من قبل} ALREADY_ENROLLED{الطالب مسجل في هذه الحلقة} HALAQA_FULL{الحلقة ممتلئة} FORBIDDEN{ليست لديك صلاحية لهذا} NOT_FOUND{لم يعد هذا السجل موجودا} IMPORT_NOT_READY{هذا الملف حُفظ أو لم تكتمل قراءته} other{تعذر تنفيذ الطلب. أعد المحاولة.}}'**
  String adminError(String code);

  /// No description provided for @platformTitle.
  ///
  /// In ar, this message translates to:
  /// **'لوحة المنصة'**
  String get platformTitle;

  /// No description provided for @addSchool.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مدرسة'**
  String get addSchool;

  /// No description provided for @addOrganization.
  ///
  /// In ar, this message translates to:
  /// **'إضافة جهة مشرفة'**
  String get addOrganization;

  /// No description provided for @schoolNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم المدرسة'**
  String get schoolNameLabel;

  /// No description provided for @adminNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم مدير المدرسة'**
  String get adminNameLabel;

  /// No description provided for @organizationLabel.
  ///
  /// In ar, this message translates to:
  /// **'الجهة المشرفة (اختياري)'**
  String get organizationLabel;

  /// No description provided for @noOrganization.
  ///
  /// In ar, this message translates to:
  /// **'بلا جهة'**
  String get noOrganization;

  /// No description provided for @featureDailyRecord.
  ///
  /// In ar, this message translates to:
  /// **'السجل اليومي'**
  String get featureDailyRecord;

  /// No description provided for @featureGuardianPortal.
  ///
  /// In ar, this message translates to:
  /// **'خدمة ولي الأمر'**
  String get featureGuardianPortal;

  /// No description provided for @scheduleAction.
  ///
  /// In ar, this message translates to:
  /// **'المواعيد'**
  String get scheduleAction;

  /// No description provided for @addSession.
  ///
  /// In ar, this message translates to:
  /// **'إضافة موعد'**
  String get addSession;

  /// No description provided for @dayLabel.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get dayLabel;

  /// No description provided for @sessionLabel.
  ///
  /// In ar, this message translates to:
  /// **'الفترة'**
  String get sessionLabel;

  /// No description provided for @startTimeLabel.
  ///
  /// In ar, this message translates to:
  /// **'وقت البداية'**
  String get startTimeLabel;

  /// No description provided for @timeFormatError.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الوقت هكذا 16:30'**
  String get timeFormatError;

  /// No description provided for @noSessions.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مواعيد'**
  String get noSessions;

  /// No description provided for @weekday.
  ///
  /// In ar, this message translates to:
  /// **'{day, select, d1{الاثنين} d2{الثلاثاء} d3{الأربعاء} d4{الخميس} d5{الجمعة} d6{السبت} d7{الأحد} other{}}'**
  String weekday(String day);

  /// No description provided for @schoolSettings.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات المدرسة'**
  String get schoolSettings;

  /// No description provided for @studyDaysLabel.
  ///
  /// In ar, this message translates to:
  /// **'أيام الدراسة'**
  String get studyDaysLabel;

  /// No description provided for @weeklySummaryDayLabel.
  ///
  /// In ar, this message translates to:
  /// **'يوم الملخص الأسبوعي'**
  String get weeklySummaryDayLabel;

  /// No description provided for @modulesTitle.
  ///
  /// In ar, this message translates to:
  /// **'وحدات إضافية'**
  String get modulesTitle;

  /// No description provided for @modulesNone.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد وحدات مفعّلة لمدرستك'**
  String get modulesNone;

  /// No description provided for @examsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاختبار المستقل'**
  String get examsTitle;

  /// No description provided for @examsReadyTab.
  ///
  /// In ar, this message translates to:
  /// **'جاهزون'**
  String get examsReadyTab;

  /// No description provided for @examsGapTab.
  ///
  /// In ar, this message translates to:
  /// **'الفجوة'**
  String get examsGapTab;

  /// No description provided for @examsSettingsTab.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get examsSettingsTab;

  /// No description provided for @examsNoneReady.
  ///
  /// In ar, this message translates to:
  /// **'لا طالب جاهز للاختبار الآن'**
  String get examsNoneReady;

  /// No description provided for @examsAssign.
  ///
  /// In ar, this message translates to:
  /// **'تعيين ممتحن'**
  String get examsAssign;

  /// No description provided for @examsExaminer.
  ///
  /// In ar, this message translates to:
  /// **'الممتحن'**
  String get examsExaminer;

  /// No description provided for @examsUnitJuz.
  ///
  /// In ar, this message translates to:
  /// **'وحدة الاختبار: كل كم جزءا'**
  String get examsUnitJuz;

  /// No description provided for @examsPassMark.
  ///
  /// In ar, this message translates to:
  /// **'حد النجاح من 100'**
  String get examsPassMark;

  /// No description provided for @examsNoGap.
  ///
  /// In ar, this message translates to:
  /// **'لا نتائج بعد'**
  String get examsNoGap;

  /// No description provided for @examsMyTitle.
  ///
  /// In ar, this message translates to:
  /// **'اختباراتي'**
  String get examsMyTitle;

  /// No description provided for @examsNoAssignments.
  ///
  /// In ar, this message translates to:
  /// **'لا اختبار معيَّن لك'**
  String get examsNoAssignments;

  /// No description provided for @examsEnterResult.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل النتيجة'**
  String get examsEnterResult;

  /// No description provided for @examsScore.
  ///
  /// In ar, this message translates to:
  /// **'الدرجة من 100'**
  String get examsScore;

  /// No description provided for @examsFromSurah.
  ///
  /// In ar, this message translates to:
  /// **'من سورة (رقم)'**
  String get examsFromSurah;

  /// No description provided for @examsFromAyah.
  ///
  /// In ar, this message translates to:
  /// **'من آية'**
  String get examsFromAyah;

  /// No description provided for @examsToSurah.
  ///
  /// In ar, this message translates to:
  /// **'إلى سورة (رقم)'**
  String get examsToSurah;

  /// No description provided for @examsToAyah.
  ///
  /// In ar, this message translates to:
  /// **'إلى آية'**
  String get examsToAyah;

  /// No description provided for @examsPass.
  ///
  /// In ar, this message translates to:
  /// **'ناجح'**
  String get examsPass;

  /// No description provided for @examsRetry.
  ///
  /// In ar, this message translates to:
  /// **'يعيد'**
  String get examsRetry;

  /// No description provided for @examsGuardianTitle.
  ///
  /// In ar, this message translates to:
  /// **'نتائج الاختبار'**
  String get examsGuardianTitle;

  /// No description provided for @examsNoResults.
  ///
  /// In ar, this message translates to:
  /// **'لا نتائج اختبار بعد'**
  String get examsNoResults;

  /// No description provided for @staffAttendanceTitle.
  ///
  /// In ar, this message translates to:
  /// **'حضور الموظفين'**
  String get staffAttendanceTitle;

  /// No description provided for @staffRecordedToday.
  ///
  /// In ar, this message translates to:
  /// **'سجّل اليوم'**
  String get staffRecordedToday;

  /// No description provided for @waitingListTitle.
  ///
  /// In ar, this message translates to:
  /// **'قائمة الانتظار'**
  String get waitingListTitle;

  /// No description provided for @waitingNone.
  ///
  /// In ar, this message translates to:
  /// **'لا طلبات'**
  String get waitingNone;

  /// No description provided for @waitingStudentName.
  ///
  /// In ar, this message translates to:
  /// **'اسم الطالب'**
  String get waitingStudentName;

  /// No description provided for @waitingGuardianName.
  ///
  /// In ar, this message translates to:
  /// **'اسم ولي الأمر'**
  String get waitingGuardianName;

  /// No description provided for @waitingAccept.
  ///
  /// In ar, this message translates to:
  /// **'قبول'**
  String get waitingAccept;

  /// No description provided for @waitingReject.
  ///
  /// In ar, this message translates to:
  /// **'رفض'**
  String get waitingReject;

  /// No description provided for @waitingWithdraw.
  ///
  /// In ar, this message translates to:
  /// **'انسحاب'**
  String get waitingWithdraw;

  /// No description provided for @waitingStatusWaiting.
  ///
  /// In ar, this message translates to:
  /// **'ينتظر'**
  String get waitingStatusWaiting;

  /// No description provided for @waitingStatusAccepted.
  ///
  /// In ar, this message translates to:
  /// **'مقبول'**
  String get waitingStatusAccepted;

  /// No description provided for @waitingStatusRejected.
  ///
  /// In ar, this message translates to:
  /// **'مرفوض'**
  String get waitingStatusRejected;

  /// No description provided for @waitingStatusWithdrawn.
  ///
  /// In ar, this message translates to:
  /// **'منسحب'**
  String get waitingStatusWithdrawn;

  /// No description provided for @whatsappConsentTitle.
  ///
  /// In ar, this message translates to:
  /// **'إشعارات واتساب عند غياب الابن'**
  String get whatsappConsentTitle;

  /// No description provided for @messagingTitle.
  ///
  /// In ar, this message translates to:
  /// **'المراسلة'**
  String get messagingTitle;

  /// No description provided for @messagingNone.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد محادثات'**
  String get messagingNone;

  /// No description provided for @messagingNew.
  ///
  /// In ar, this message translates to:
  /// **'محادثة جديدة'**
  String get messagingNew;

  /// No description provided for @messagingWithAdmin.
  ///
  /// In ar, this message translates to:
  /// **'الإدارة'**
  String get messagingWithAdmin;

  /// No description provided for @messagingReviewNotice.
  ///
  /// In ar, this message translates to:
  /// **'قد تراجع المدرسة هذه المحادثات'**
  String get messagingReviewNotice;

  /// No description provided for @messagingTeacherAway.
  ///
  /// In ar, this message translates to:
  /// **'المعلم خارج ساعات الرد، وسيصلك الرد لاحقا'**
  String get messagingTeacherAway;

  /// No description provided for @messagingWrite.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رسالة'**
  String get messagingWrite;

  /// No description provided for @messagingSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get messagingSend;

  /// No description provided for @messagingClosed.
  ///
  /// In ar, this message translates to:
  /// **'المحادثة مغلقة'**
  String get messagingClosed;

  /// No description provided for @messagingTo.
  ///
  /// In ar, this message translates to:
  /// **'إلى'**
  String get messagingTo;

  /// No description provided for @messagingStudent.
  ///
  /// In ar, this message translates to:
  /// **'الابن'**
  String get messagingStudent;

  /// No description provided for @transfersTitle.
  ///
  /// In ar, this message translates to:
  /// **'التحويل بين المدارس'**
  String get transfersTitle;

  /// No description provided for @transfersNone.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تحويلات'**
  String get transfersNone;

  /// No description provided for @transfersRedeem.
  ///
  /// In ar, this message translates to:
  /// **'إدخال رمز تحويل'**
  String get transfersRedeem;

  /// No description provided for @transfersCode.
  ///
  /// In ar, this message translates to:
  /// **'الرمز'**
  String get transfersCode;

  /// No description provided for @transfersApprove.
  ///
  /// In ar, this message translates to:
  /// **'موافقة'**
  String get transfersApprove;

  /// No description provided for @transfersComplete.
  ///
  /// In ar, this message translates to:
  /// **'إكمال التحويل'**
  String get transfersComplete;

  /// No description provided for @transfersIncoming.
  ///
  /// In ar, this message translates to:
  /// **'وارد'**
  String get transfersIncoming;

  /// No description provided for @transfersOutgoing.
  ///
  /// In ar, this message translates to:
  /// **'صادر'**
  String get transfersOutgoing;

  /// No description provided for @transfersStatusClaimed.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الموافقة'**
  String get transfersStatusClaimed;

  /// No description provided for @transfersStatusReady.
  ///
  /// In ar, this message translates to:
  /// **'جاهز للإكمال'**
  String get transfersStatusReady;

  /// No description provided for @transfersStatusCompleted.
  ///
  /// In ar, this message translates to:
  /// **'مكتمل'**
  String get transfersStatusCompleted;

  /// No description provided for @transfersGuardianButton.
  ///
  /// In ar, this message translates to:
  /// **'رمز تحويل إلى مدرسة أخرى'**
  String get transfersGuardianButton;

  /// No description provided for @transfersCodeHelp.
  ///
  /// In ar, this message translates to:
  /// **'أعطِ هذا الرمز للمدرسة الجديدة. ينتهي قريبا ويُستعمل مرة واحدة.'**
  String get transfersCodeHelp;

  /// No description provided for @reportsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تقرير الحلقة'**
  String get reportsTitle;

  /// No description provided for @reportsPrint.
  ///
  /// In ar, this message translates to:
  /// **'طباعة'**
  String get reportsPrint;

  /// No description provided for @reportsStruggling.
  ///
  /// In ar, this message translates to:
  /// **'يحتاجون متابعة'**
  String get reportsStruggling;

  /// No description provided for @reportsStudents.
  ///
  /// In ar, this message translates to:
  /// **'الطلاب'**
  String get reportsStudents;

  /// No description provided for @reportsSolid.
  ///
  /// In ar, this message translates to:
  /// **'الصفحات الراسخة'**
  String get reportsSolid;

  /// No description provided for @orgStatsTitle.
  ///
  /// In ar, this message translates to:
  /// **'إحصاءات الجهة'**
  String get orgStatsTitle;

  /// No description provided for @orgStatsSuppressed.
  ///
  /// In ar, this message translates to:
  /// **'لا تظهر الأرقام لمجموعة صغيرة'**
  String get orgStatsSuppressed;

  /// No description provided for @orgStatsTotal.
  ///
  /// In ar, this message translates to:
  /// **'المجموع'**
  String get orgStatsTotal;

  /// No description provided for @examsSavedOffline.
  ///
  /// In ar, this message translates to:
  /// **'حُفظت النتيجة على الجهاز وستُرسل عند عودة الاتصال'**
  String get examsSavedOffline;

  /// No description provided for @examsPendingBanner.
  ///
  /// In ar, this message translates to:
  /// **'نتائج بانتظار الإرسال'**
  String get examsPendingBanner;

  /// No description provided for @examsSendNow.
  ///
  /// In ar, this message translates to:
  /// **'أرسل الآن'**
  String get examsSendNow;

  /// No description provided for @notesTitle.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات'**
  String get notesTitle;

  /// No description provided for @notesNone.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد ملاحظات'**
  String get notesNone;

  /// No description provided for @notesAdd.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة جديدة'**
  String get notesAdd;

  /// No description provided for @notesBody.
  ///
  /// In ar, this message translates to:
  /// **'نص الملاحظة'**
  String get notesBody;

  /// No description provided for @notesAudio.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة صوتية'**
  String get notesAudio;

  /// No description provided for @notesAudioGone.
  ///
  /// In ar, this message translates to:
  /// **'حُذف التسجيل بعد مدة الحفظ'**
  String get notesAudioGone;

  /// No description provided for @voiceTitle.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة صوتية'**
  String get voiceTitle;

  /// No description provided for @voiceRecord.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ التسجيل'**
  String get voiceRecord;

  /// No description provided for @voiceStop.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف'**
  String get voiceStop;

  /// No description provided for @voiceSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get voiceSend;

  /// No description provided for @voiceDiscard.
  ///
  /// In ar, this message translates to:
  /// **'تجاهل'**
  String get voiceDiscard;

  /// No description provided for @voiceNoPermission.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد إذن للميكروفون'**
  String get voiceNoPermission;

  /// No description provided for @voiceMax.
  ///
  /// In ar, this message translates to:
  /// **'الحد الأقصى 60 ثانية'**
  String get voiceMax;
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
