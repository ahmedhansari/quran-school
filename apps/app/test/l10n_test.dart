import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/app.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

import 'features/auth/fake_auth.dart';

void main() {
  testWidgets('Defaults to Arabic RTL with AppLocalizations and Arabic font', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      // A signed-out device that does not touch the real secure storage.
      ProviderScope(
        overrides: Device().overrides(),
        child: const QuranSchoolApp(),
      ),
    );
    await tester.pumpAndSettle();

    final BuildContext context = tester.element(find.byType(Scaffold));
    expect(Localizations.localeOf(context).languageCode, 'ar');
    expect(Directionality.of(context), TextDirection.rtl);

    final l10n = AppLocalizations.of(context);
    expect(l10n, isNotNull);
    expect(find.text(l10n!.appTitle), findsOneWidget);

    final theme = Theme.of(context);
    expect(theme.textTheme.bodyMedium?.fontFamily, isNotNull);
  });
}
