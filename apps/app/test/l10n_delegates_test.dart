import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the generated delegate list is never used: its content depends on the Flutter release', () {
    final offenders = [
      for (final dir in ['lib', 'test'])
        for (final f in Directory(
          dir,
        ).listSync(recursive: true).whereType<File>())
          if (f.path.endsWith('.dart') &&
              !f.path.replaceAll(r'\', '/').contains('l10n/app_localizations') &&
              !f.path.endsWith('l10n_delegates_test.dart'))
            if (f.readAsStringSync().contains(
              'AppLocalizations.localizationsDelegates',
            ))
              f.path,
    ];
    expect(
      offenders,
      isEmpty,
      reason: 'use appLocalizationsDelegates from lib/l10n/delegates.dart',
    );
  });
}
