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
}
