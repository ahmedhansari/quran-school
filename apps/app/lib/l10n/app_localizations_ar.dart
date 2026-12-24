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
  String get modulesTitle => 'وحدات إضافية';

  @override
  String get modulesNone => 'لا توجد وحدات مفعّلة لمدرستك';

  @override
  String get examsTitle => 'الاختبار المستقل';

  @override
  String get examsReadyTab => 'جاهزون';

  @override
  String get examsGapTab => 'الفجوة';

  @override
  String get examsSettingsTab => 'الإعدادات';

  @override
  String get examsNoneReady => 'لا طالب جاهز للاختبار الآن';

  @override
  String get examsAssign => 'تعيين ممتحن';

  @override
  String get examsExaminer => 'الممتحن';

  @override
  String get examsUnitJuz => 'وحدة الاختبار: كل كم جزءا';

  @override
  String get examsPassMark => 'حد النجاح من 100';

  @override
  String get examsNoGap => 'لا نتائج بعد';

  @override
  String get examsMyTitle => 'اختباراتي';

  @override
  String get examsNoAssignments => 'لا اختبار معيَّن لك';

  @override
  String get examsEnterResult => 'تسجيل النتيجة';

  @override
  String get examsScore => 'الدرجة من 100';

  @override
  String get examsFromSurah => 'من سورة (رقم)';

  @override
  String get examsFromAyah => 'من آية';

  @override
  String get examsToSurah => 'إلى سورة (رقم)';

  @override
  String get examsToAyah => 'إلى آية';

  @override
  String get examsPass => 'ناجح';

  @override
  String get examsRetry => 'يعيد';

  @override
  String get examsGuardianTitle => 'نتائج الاختبار';

  @override
  String get examsNoResults => 'لا نتائج اختبار بعد';

  @override
  String get staffAttendanceTitle => 'حضور الموظفين';

  @override
  String get staffRecordedToday => 'سجّل اليوم';

  @override
  String get waitingListTitle => 'قائمة الانتظار';

  @override
  String get waitingNone => 'لا طلبات';

  @override
  String get waitingStudentName => 'اسم الطالب';

  @override
  String get waitingGuardianName => 'اسم ولي الأمر';

  @override
  String get waitingAccept => 'قبول';

  @override
  String get waitingReject => 'رفض';

  @override
  String get waitingWithdraw => 'انسحاب';

  @override
  String get waitingStatusWaiting => 'ينتظر';

  @override
  String get waitingStatusAccepted => 'مقبول';

  @override
  String get waitingStatusRejected => 'مرفوض';

  @override
  String get waitingStatusWithdrawn => 'منسحب';

  @override
  String get whatsappConsentTitle => 'إشعارات واتساب عند غياب الابن';

  @override
  String get messagingTitle => 'المراسلة';

  @override
  String get messagingNone => 'لا توجد محادثات';

  @override
  String get messagingNew => 'محادثة جديدة';

  @override
  String get messagingWithAdmin => 'الإدارة';

  @override
  String get messagingReviewNotice => 'قد تراجع المدرسة هذه المحادثات';

  @override
  String get messagingTeacherAway =>
      'المعلم خارج ساعات الرد، وسيصلك الرد لاحقا';

  @override
  String get messagingWrite => 'اكتب رسالة';

  @override
  String get messagingSend => 'إرسال';

  @override
  String get messagingClosed => 'المحادثة مغلقة';

  @override
  String get messagingTo => 'إلى';

  @override
  String get messagingStudent => 'الابن';

  @override
  String get transfersTitle => 'التحويل بين المدارس';

  @override
  String get transfersNone => 'لا توجد تحويلات';

  @override
  String get transfersRedeem => 'إدخال رمز تحويل';

  @override
  String get transfersCode => 'الرمز';

  @override
  String get transfersApprove => 'موافقة';

  @override
  String get transfersComplete => 'إكمال التحويل';

  @override
  String get transfersIncoming => 'وارد';

  @override
  String get transfersOutgoing => 'صادر';

  @override
  String get transfersStatusClaimed => 'بانتظار الموافقة';

  @override
  String get transfersStatusReady => 'جاهز للإكمال';

  @override
  String get transfersStatusCompleted => 'مكتمل';

  @override
  String get transfersGuardianButton => 'رمز تحويل إلى مدرسة أخرى';

  @override
  String get transfersCodeHelp =>
      'أعطِ هذا الرمز للمدرسة الجديدة. ينتهي قريبا ويُستعمل مرة واحدة.';

  @override
  String get reportsTitle => 'تقرير الحلقة';

  @override
  String get reportsPrint => 'طباعة';

  @override
  String get reportsStruggling => 'يحتاجون متابعة';

  @override
  String get reportsStudents => 'الطلاب';

  @override
  String get reportsSolid => 'الصفحات الراسخة';

  @override
  String get orgStatsTitle => 'إحصاءات الجهة';

  @override
  String get orgStatsSuppressed => 'لا تظهر الأرقام لمجموعة صغيرة';

  @override
  String get orgStatsTotal => 'المجموع';

  @override
  String get examsSavedOffline =>
      'حُفظت النتيجة على الجهاز وستُرسل عند عودة الاتصال';

  @override
  String get examsPendingBanner => 'نتائج بانتظار الإرسال';

  @override
  String get examsSendNow => 'أرسل الآن';

  @override
  String get notesTitle => 'ملاحظات';

  @override
  String get notesNone => 'لا توجد ملاحظات';

  @override
  String get notesAdd => 'ملاحظة جديدة';

  @override
  String get notesBody => 'نص الملاحظة';

  @override
  String get notesAudio => 'ملاحظة صوتية';

  @override
  String get notesAudioGone => 'حُذف التسجيل بعد مدة الحفظ';

  @override
  String get voiceTitle => 'ملاحظة صوتية';

  @override
  String get voiceRecord => 'ابدأ التسجيل';

  @override
  String get voiceStop => 'إيقاف';

  @override
  String get voiceSend => 'إرسال';

  @override
  String get voiceDiscard => 'تجاهل';

  @override
  String get voiceNoPermission => 'لا يوجد إذن للميكروفون';

  @override
  String get voiceMax => 'الحد الأقصى 60 ثانية';
}
