import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

/// The localization delegates of the app. Written by hand because `flutter gen-l10n` emits a different
/// list from one Flutter release to the next (`flutter_localizations` or `material_ui`), and the wrong
/// one leaves every Material widget without its localizations. The material ones must come from `material_ui`.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];
