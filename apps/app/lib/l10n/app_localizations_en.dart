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
  String get teacherSetupButton => 'لدي كود تفعيل، أو نسيت كلمة المرور';

  @override
  String get guardianLinkTitle => 'ربط ولي الأمر';

  @override
  String get guardianLinkHint => 'أدخل كود الربط الذي استلمته من المدرسة';

  @override
  String get setupCodeTitle => 'تفعيل حساب المعلم أو ولي الأمر';

  @override
  String get setupCodeHint => 'أدخل كود التفعيل الذي أعطاك إياه مدير المدرسة';

  @override
  String get linkCodeLabel => 'كود الربط';

  @override
  String get scanQrButton => 'مسح رمز QR';

  @override
  String get scanQrTitle => 'وجّه الكاميرا نحو رمز QR';

  @override
  String get scanQrCameraError =>
      'تعذّر تشغيل الكاميرا. اسمح للتطبيق باستخدامها، أو اكتب الكود يدوياً.';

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

  @override
  String get myHalaqatTitle => 'حلقاتي';

  @override
  String get noHalaqat =>
      'لا توجد حلقات على هذا الجهاز بعد. اتصل بالإنترنت ثم زامن.';

  @override
  String get noStudents => 'لا يوجد طلاب في هذه الحلقة.';

  @override
  String suggestedRange(String range) {
    return 'المقترح: $range';
  }

  @override
  String recitedRange(String range, int grade) {
    return 'سُمّع: $range · التقدير $grade';
  }

  @override
  String get noPlan => 'لا توجد خطة';

  @override
  String get noSuggestion => 'حدد النطاق';

  @override
  String get typeNew => 'حفظ جديد';

  @override
  String get typeMinor => 'مراجعة صغرى';

  @override
  String get typeMajor => 'مراجعة كبرى';

  @override
  String get editRange => 'تعديل النطاق';

  @override
  String get fromLabel => 'من';

  @override
  String get toLabel => 'إلى';

  @override
  String get surahLabel => 'السورة';

  @override
  String get ayahLabel => 'الآية';

  @override
  String get invalidRange => 'النطاق غير صحيح';

  @override
  String get confirmButton => 'تأكيد';

  @override
  String pageNumber(int page) {
    return 'صفحة $page';
  }

  @override
  String pageSpan(int first, int last) {
    return 'الصفحات $first–$last';
  }

  @override
  String get errorTagsLabel => 'وسوم الأخطاء (اختياري)';

  @override
  String get tagHifz => 'حفظ';

  @override
  String get tagTajweed => 'تجويد';

  @override
  String get tagTashkeel => 'تشكيل';

  @override
  String get tagHesitation => 'تردد';

  @override
  String get gradeLabel => 'التقدير (اللمسة تحفظ)';

  @override
  String get todayRecitations => 'تسميع اليوم';

  @override
  String get correctionTitle => 'تصحيح تسميع';

  @override
  String get editButton => 'تعديل';

  @override
  String recitationSaved(String name) {
    return 'حُفظ تسميع $name، بانتظار المزامنة';
  }

  @override
  String get mushafMissing =>
      'بيانات المصحف لم تُنزَّل بعد. اتصل بالإنترنت ثم زامن.';

  @override
  String get planButton => 'خطة الحفظ';

  @override
  String get planTitle => 'خطة الحفظ';

  @override
  String get planDirection => 'الاتجاه';

  @override
  String get planForward => 'من البقرة';

  @override
  String get planBackward => 'من الناس';

  @override
  String get planStart => 'موضع البداية';

  @override
  String get planDailyNew => 'مقدار الحفظ اليومي';

  @override
  String get planUnitAyahs => 'آيات';

  @override
  String get planUnitLines => 'أسطر';

  @override
  String get planUnitThumns => 'أثمان';

  @override
  String get planMinor => 'المراجعة الصغرى (صفحات)';

  @override
  String get planMajor => 'المراجعة الكبرى (أحزاب)';

  @override
  String get planMajorInvalid => 'من نصف حزب فأكثر، أو 0 لإيقافها';

  @override
  String get planSaved => 'حُفظت الخطة.';

  @override
  String get planOffline => 'حفظ الخطة يحتاج اتصالاً بالإنترنت.';

  @override
  String get planFailed => 'تعذر حفظ الخطة.';

  @override
  String get invalidValue => 'قيمة غير صحيحة';

  @override
  String get attendanceTitle => 'الحضور';

  @override
  String get attendancePresent => 'حاضر';

  @override
  String get attendanceAbsent => 'غائب';

  @override
  String get attendanceLate => 'متأخر';

  @override
  String get attendanceExcused => 'مستأذن';

  @override
  String attendanceSummary(int present, int absent, int late, int excused) {
    return 'حاضر $present · غائب $absent · متأخر $late · مستأذن $excused';
  }

  @override
  String get allPresent => 'الكل حاضر';

  @override
  String get sessionFirst => 'الأولى';

  @override
  String get sessionSecond => 'الثانية';

  @override
  String get attendanceSaved => 'حُفظ الحضور.';

  @override
  String get myChildrenTitle => 'أبنائي';

  @override
  String get noChildren => 'لا يوجد طلاب مرتبطون بحسابك.';

  @override
  String get guardianDisabled => 'خدمة ولي الأمر غير مفعلة في مدرستك بعد.';

  @override
  String get loadFailed => 'تعذر تحميل البيانات.';

  @override
  String get retryButton => 'إعادة المحاولة';

  @override
  String get timelineTab => 'السجل';

  @override
  String get progressTab => 'التقدم';

  @override
  String get noRecords => 'لا توجد سجلات بعد.';

  @override
  String recitationLine(String type, String range) {
    return '$type: $range';
  }

  @override
  String gradeValue(int grade) {
    return 'التقدير $grade';
  }

  @override
  String memorizedPages(String pages) {
    return 'المحفوظ: $pages صفحة';
  }

  @override
  String solidPages(String pages) {
    return 'الثابت: $pages صفحة';
  }

  @override
  String juzApprox(String juz) {
    return 'نحو $juz جزء';
  }

  @override
  String get solidExplain => 'الثابت هو ما نالت آخر مراجعة له 4 أو 5.';

  @override
  String get notificationsTitle => 'الإشعارات';

  @override
  String get noNotifications => 'لا توجد إشعارات.';

  @override
  String absenceNotice(String name, String date) {
    return 'غاب $name يوم $date';
  }

  @override
  String summaryNotice(String name, int present, int absent, int recitations) {
    return 'ملخص $name: حضر $present، غاب $absent، وعدد التسميعات $recitations';
  }

  @override
  String get frequencyTitle => 'ملخص الأبناء';

  @override
  String get frequencyDaily => 'يومي';

  @override
  String get frequencyWeekly => 'أسبوعي';

  @override
  String get frequencyOff => 'إيقاف';

  @override
  String get saveFailed => 'تعذر الحفظ. تحقق من الإنترنت.';

  @override
  String get dashboardTitle => 'لوحة المدرسة';

  @override
  String get range7 => '7 أيام';

  @override
  String get range30 => '30 يوماً';

  @override
  String get solidTotal => 'الحفظ الثابت (صفحات)';

  @override
  String get newPagesTotal => 'الحفظ الجديد (صفحات)';

  @override
  String get attendanceRate => 'نسبة الحضور';

  @override
  String get reviewSuccess => 'المراجعة الناجحة';

  @override
  String get strugglingCount => 'المتعثرون';

  @override
  String get strugglingTitle => 'طلاب يحتاجون متابعة';

  @override
  String get halaqatTitle => 'الحلقات';

  @override
  String halaqaLine(String attendance, String newPages, String solid) {
    return 'حضور $attendance · جديد $newPages · ثابت $solid';
  }

  @override
  String get attendanceCurve => 'الحضور يوماً بيوم';

  @override
  String get reasonLowGrades => 'تقديرات ضعيفة متتالية';

  @override
  String get reasonAbsence => 'غياب متكرر';

  @override
  String cachedNumbers(String date) {
    return 'لا يوجد اتصال. أرقام محفوظة بتاريخ $date';
  }

  @override
  String get studentReport => 'تقرير الطالب';

  @override
  String reportTitle(String name) {
    return 'تقرير الطالب: $name';
  }

  @override
  String reportPeriod(String from, String to) {
    return 'الفترة من $from إلى $to';
  }

  @override
  String get reportDate => 'التاريخ';

  @override
  String get reportType => 'النوع';

  @override
  String get reportRange => 'المقطع';

  @override
  String get reportGrade => 'التقدير';

  @override
  String get syncErrorDisabled =>
      'لم يُفعَّل السجل اليومي لمدرستك بعد. سجلاتك محفوظة على الجهاز.';

  @override
  String staleBanner(int count) {
    return 'سجلات غير مرسلة منذ أكثر من 24 ساعة: $count. اضغط للمزامنة.';
  }

  @override
  String get adminTitle => 'إدارة المدرسة';

  @override
  String get studentsTab => 'الطلاب';

  @override
  String get halaqatTab => 'الحلقات';

  @override
  String get staffTab => 'المعلمون';

  @override
  String get addButton => 'إضافة';

  @override
  String get editAction => 'تعديل';

  @override
  String get searchStudents => 'ابحث باسم الطالب';

  @override
  String get noItems => 'لا يوجد شيء بعد';

  @override
  String get prevPage => 'السابق';

  @override
  String get nextPage => 'التالي';

  @override
  String get requiredField => 'هذا الحقل مطلوب';

  @override
  String get genderLabel => 'الجنس';

  @override
  String get genderMale => 'ذكر';

  @override
  String get genderFemale => 'أنثى';

  @override
  String get statusLabel => 'الحالة';

  @override
  String get statusActive => 'نشط';

  @override
  String get statusGraduated => 'متخرج';

  @override
  String get statusTransferred => 'منقول';

  @override
  String get statusLeft => 'منقطع';

  @override
  String get statusSuspended => 'موقوفة';

  @override
  String get enrollAction => 'تسجيل في حلقة';

  @override
  String get unenrollAction => 'إنهاء التسجيل في الحلقة';

  @override
  String get unenrollConfirm =>
      'سينتهي تسجيل الطالب في حلقته الحالية، ويبقى سجله السابق محفوظا.';

  @override
  String get guardianCodeAction => 'كود ولي الأمر';

  @override
  String get halaqaLabel => 'الحلقة';

  @override
  String get nameLabel => 'الاسم';

  @override
  String get phoneNumberLabel => 'رقم الهاتف';

  @override
  String get roleLabel => 'الدور';

  @override
  String get roleTeacherOption => 'معلم';

  @override
  String get roleSupervisorOption => 'مشرف';

  @override
  String get levelLabel => 'المستوى (اختياري)';

  @override
  String get maxStudentsLabel => 'أقصى عدد للطلاب';

  @override
  String get assignTeacherAction => 'تعيين معلم';

  @override
  String get teacherLabel => 'المعلم';

  @override
  String get resetCodeAction => 'كود تفعيل جديد';

  @override
  String get devicesAction => 'الأجهزة';

  @override
  String get noDevices => 'لم يسجل الدخول من أي جهاز';

  @override
  String get revokeAction => 'سحب الجهاز';

  @override
  String get revokedLabel => 'مسحوب';

  @override
  String get revokeConfirm =>
      'سيخرج الحساب من هذا الجهاز وتمحى بياناته المحلية عند أول اتصال، ومعها أي سجلات لم ترسل بعد.';

  @override
  String get codeTitle => 'الكود';

  @override
  String get codeOnce => 'يظهر هذا الكود مرة واحدة. سلّمه لصاحبه الآن.';

  @override
  String get noCodeExisting =>
      'هذا الرقم له حساب من قبل، ويدخل بكلمة مروره نفسها.';

  @override
  String get closeButton => 'إغلاق';

  @override
  String get doneMessage => 'تم الحفظ';

  @override
  String get importTitle => 'استيراد من Excel';

  @override
  String get importIntro =>
      'نزّل قالب المدرسة، واملأه، ثم ارفعه. لا يُحفظ شيء قبل أن تراجع النتيجة وتؤكدها.';

  @override
  String get downloadTemplate => 'تنزيل القالب';

  @override
  String get pickWorkbook => 'اختيار الملف ورفعه';

  @override
  String get importReading => 'جار قراءة الملف';

  @override
  String get importStillReading =>
      'ما زال الملف قيد القراءة. أعد المحاولة بعد قليل.';

  @override
  String importSummary(int students, int teachers, int guardians, int errors) {
    return 'الصفوف الصالحة: $students طالب، $teachers معلم، $guardians ولي أمر. صفوف فيها أخطاء: $errors.';
  }

  @override
  String importRowError(String sheet, int row, String message) {
    return '$sheet، صف $row: $message';
  }

  @override
  String get importCommit => 'حفظ الصفوف الصالحة';

  @override
  String get importSaved => 'تم الحفظ';

  @override
  String get printCodes => 'طباعة أو مشاركة الأكواد';

  @override
  String get codesPdfTitle => 'أكواد التفعيل';

  @override
  String get codesPdfHint =>
      'في شاشة الدخول اختر «لدي كود تفعيل»، ثم أدخل رقم هاتفك والكود. الكود صالح لمدة 7 أيام.';

  @override
  String importErrorMessage(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'MISSING_NAME': 'اسم الطالب مطلوب',
      'INVALID_GENDER': 'الجنس يجب أن يكون ذكر أو أنثى',
      'INVALID_DATE': 'التاريخ غير صحيح',
      'UNKNOWN_HALAQA': 'الحلقة غير موجودة في المدرسة',
      'HALAQA_FULL': 'الحلقة بلغت أقصى عدد',
      'MISSING_GUARDIAN_NAME': 'اسم ولي الأمر مطلوب مع رقمه',
      'INVALID_PHONE': 'رقم الهاتف غير صحيح',
      'INVALID_RELATION': 'الصلة يجب أن تكون أب أو أم أو آخر',
      'DUPLICATE_IN_FILE': 'هذا الطالب مكرر في الملف',
      'MISSING_PHONE': 'رقم الهاتف مطلوب',
      'NOT_A_WORKBOOK': 'الملف ليس ملف Excel',
      'MISSING_SHEET': 'ورقة الطلاب غير موجودة، استعمل القالب',
      'MISSING_COLUMN': 'عمود مطلوب غير موجود، استعمل القالب',
      'TOO_MANY_ROWS': 'الملف أكبر من المسموح',
      'other': 'تعذرت قراءة هذا الصف',
    });
    return '$_temp0';
  }

  @override
  String adminError(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'OFFLINE': 'لا يوجد اتصال. الإدارة تحتاج إلى الإنترنت.',
      'VALIDATION_FAILED': 'تأكد من البيانات، خاصة رقم الهاتف',
      'ALREADY_MEMBER': 'هذا الرقم مضاف بهذا الدور من قبل',
      'ALREADY_ENROLLED': 'الطالب مسجل في هذه الحلقة',
      'HALAQA_FULL': 'الحلقة ممتلئة',
      'FORBIDDEN': 'ليست لديك صلاحية لهذا',
      'NOT_FOUND': 'لم يعد هذا السجل موجودا',
      'IMPORT_NOT_READY': 'هذا الملف حُفظ أو لم تكتمل قراءته',
      'other': 'تعذر تنفيذ الطلب. أعد المحاولة.',
    });
    return '$_temp0';
  }

  @override
  String get platformTitle => 'لوحة المنصة';

  @override
  String get addSchool => 'إضافة مدرسة';

  @override
  String get addOrganization => 'إضافة جهة مشرفة';

  @override
  String get schoolNameLabel => 'اسم المدرسة';

  @override
  String get adminNameLabel => 'اسم مدير المدرسة';

  @override
  String get organizationLabel => 'الجهة المشرفة (اختياري)';

  @override
  String get noOrganization => 'بلا جهة';

  @override
  String get featureDailyRecord => 'السجل اليومي';

  @override
  String get featureGuardianPortal => 'خدمة ولي الأمر';

  @override
  String get scheduleAction => 'المواعيد';

  @override
  String get addSession => 'إضافة موعد';

  @override
  String get dayLabel => 'اليوم';

  @override
  String get sessionLabel => 'الفترة';

  @override
  String get startTimeLabel => 'وقت البداية';

  @override
  String get timeFormatError => 'اكتب الوقت هكذا 16:30';

  @override
  String get noSessions => 'لا توجد مواعيد';

  @override
  String weekday(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'd1': 'الاثنين',
      'd2': 'الثلاثاء',
      'd3': 'الأربعاء',
      'd4': 'الخميس',
      'd5': 'الجمعة',
      'd6': 'السبت',
      'd7': 'الأحد',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get schoolSettings => 'إعدادات المدرسة';

  @override
  String get studyDaysLabel => 'أيام الدراسة';

  @override
  String get weeklySummaryDayLabel => 'يوم الملخص الأسبوعي';

  @override
  String get modulesTitle => 'Extra modules';

  @override
  String get modulesNone => 'No modules are switched on for your school';

  @override
  String get examsTitle => 'Independent exam';

  @override
  String get examsReadyTab => 'Ready';

  @override
  String get examsGapTab => 'Gap';

  @override
  String get examsSettingsTab => 'Settings';

  @override
  String get examsNoneReady => 'No student is ready for an exam';

  @override
  String get examsAssign => 'Assign examiner';

  @override
  String get examsExaminer => 'Examiner';

  @override
  String get examsUnitJuz => 'Exam unit: how many juz';

  @override
  String get examsPassMark => 'Pass mark out of 100';

  @override
  String get examsNoGap => 'No results yet';

  @override
  String get examsMyTitle => 'My exams';

  @override
  String get examsNoAssignments => 'No exam is assigned to you';

  @override
  String get examsEnterResult => 'Record result';

  @override
  String get examsScore => 'Score out of 100';

  @override
  String get examsFromSurah => 'From surah (number)';

  @override
  String get examsFromAyah => 'From ayah';

  @override
  String get examsToSurah => 'To surah (number)';

  @override
  String get examsToAyah => 'To ayah';

  @override
  String get examsPass => 'Pass';

  @override
  String get examsRetry => 'Retry';

  @override
  String get examsGuardianTitle => 'Exam results';

  @override
  String get examsNoResults => 'No exam results yet';

  @override
  String get staffAttendanceTitle => 'Staff attendance';

  @override
  String get staffRecordedToday => 'Recorded today';

  @override
  String get waitingListTitle => 'Waiting list';

  @override
  String get waitingNone => 'No requests';

  @override
  String get waitingStudentName => 'Student name';

  @override
  String get waitingGuardianName => 'Guardian name';

  @override
  String get waitingAccept => 'Accept';

  @override
  String get waitingReject => 'Reject';

  @override
  String get waitingWithdraw => 'Withdrawn';

  @override
  String get waitingStatusWaiting => 'Waiting';

  @override
  String get waitingStatusAccepted => 'Accepted';

  @override
  String get waitingStatusRejected => 'Rejected';

  @override
  String get waitingStatusWithdrawn => 'Withdrawn';

  @override
  String get whatsappConsentTitle => 'WhatsApp notice when my child is absent';

  @override
  String get messagingTitle => 'Messages';

  @override
  String get messagingNone => 'No conversations';

  @override
  String get messagingNew => 'New conversation';

  @override
  String get messagingWithAdmin => 'Administration';

  @override
  String get messagingReviewNotice =>
      'The school may review these conversations';

  @override
  String get messagingTeacherAway =>
      'The teacher is outside reply hours; you will get an answer later';

  @override
  String get messagingWrite => 'Write a message';

  @override
  String get messagingSend => 'Send';

  @override
  String get messagingClosed => 'This conversation is closed';

  @override
  String get messagingTo => 'To';

  @override
  String get messagingStudent => 'Child';

  @override
  String get transfersTitle => 'School transfers';

  @override
  String get transfersNone => 'No transfers';

  @override
  String get transfersRedeem => 'Enter a transfer code';

  @override
  String get transfersCode => 'Code';

  @override
  String get transfersApprove => 'Approve';

  @override
  String get transfersComplete => 'Complete transfer';

  @override
  String get transfersIncoming => 'Incoming';

  @override
  String get transfersOutgoing => 'Outgoing';

  @override
  String get transfersStatusClaimed => 'Waiting for approval';

  @override
  String get transfersStatusReady => 'Ready to complete';

  @override
  String get transfersStatusCompleted => 'Completed';

  @override
  String get transfersGuardianButton => 'Transfer code for another school';

  @override
  String get transfersCodeHelp =>
      'Give this code to the new school. It expires soon and works once.';

  @override
  String get reportsTitle => 'Halaqa report';

  @override
  String get reportsPrint => 'Print';

  @override
  String get reportsStruggling => 'Need follow-up';

  @override
  String get reportsStudents => 'Students';

  @override
  String get reportsSolid => 'Solid pages';

  @override
  String get orgStatsTitle => 'Organisation statistics';

  @override
  String get orgStatsSuppressed => 'Numbers are hidden for a small group';

  @override
  String get orgStatsTotal => 'Total';

  @override
  String get examsSavedOffline =>
      'The result is saved on this device and will be sent when you are back online';

  @override
  String get examsPendingBanner => 'Results waiting to be sent';

  @override
  String get examsSendNow => 'Send now';

  @override
  String get notesTitle => 'Notes';

  @override
  String get notesNone => 'No notes';

  @override
  String get notesAdd => 'New note';

  @override
  String get notesBody => 'Note text';

  @override
  String get notesAudio => 'Voice note';

  @override
  String get notesAudioGone =>
      'The recording was deleted after the retention period';

  @override
  String get voiceTitle => 'Voice note';

  @override
  String get voiceRecord => 'Start recording';

  @override
  String get voiceStop => 'Stop';

  @override
  String get voiceSend => 'Send';

  @override
  String get voiceDiscard => 'Discard';

  @override
  String get voiceNoPermission => 'No microphone permission';

  @override
  String get voiceMax => 'Maximum 60 seconds';
}
