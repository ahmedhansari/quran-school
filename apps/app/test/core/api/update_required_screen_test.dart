import 'package:quran_school_app/l10n/delegates.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/app.dart';
import 'package:quran_school_app/core/api/update_required_screen.dart';
import 'package:quran_school_app/core/api/update_required_state.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

void main() {
  testWidgets('UpdateRequiredScreen renders localized Arabic RTL copy',
      (WidgetTester tester) async {
    var retried = false;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: UpdateRequiredScreen(
          state: const UpdateRequiredState(
            message: 'Update the app to 2.0.0 or newer',
          ),
          onRetry: () {
            retried = true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final l10n = AppLocalizations.of(
      tester.element(find.byType(UpdateRequiredScreen)),
    )!;

    expect(find.text(l10n.updateRequiredTitle), findsOneWidget);
    expect(find.text(l10n.updateRequiredMessage), findsOneWidget);
    expect(find.text('Update the app to 2.0.0 or newer'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(UpdateRequiredScreen))),
      TextDirection.rtl,
    );

    await tester.tap(find.text(l10n.updateRequiredRetryButton));
    await tester.pump();
    expect(retried, isTrue);
  });

  testWidgets('UpdateRequiredScreen renders localized English LTR copy',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: UpdateRequiredScreen(
          state: UpdateRequiredState(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final l10n = AppLocalizations.of(
      tester.element(find.byType(UpdateRequiredScreen)),
    )!;

    expect(find.text(l10n.updateRequiredTitle), findsOneWidget);
    expect(find.text(l10n.updateRequiredMessage), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(UpdateRequiredScreen))),
      TextDirection.ltr,
    );
  });

  testWidgets('QuranSchoolApp shows UpdateRequiredScreen when 426 state is set',
      (WidgetTester tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(appUpdateRequiredProvider.notifier).requireUpdate(
          const UpdateRequiredState(message: 'Update the app to 2.0.0 or newer'),
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const QuranSchoolApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(UpdateRequiredScreen), findsOneWidget);
  });
}
