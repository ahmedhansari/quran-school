import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/auth/session_controller.dart';
import 'package:quran_school_app/core/db/database_providers.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/auth/home_screen.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';
import 'package:quran_school_app/l10n/delegates.dart';

void main() {
  test('the profile keeps the organisations it supervises across a restart, and old saved profiles have none', () {
    const p = Profile(userId: 'u', displayName: 'x', memberships: [], organizations: [Organization(id: 'o1', name: 'جمعية النور')]);
    expect(Profile.fromJson(p.toJson()).organizations.single.name, 'جمعية النور');
    expect(Profile.fromJson({'user_id': 'u', 'display_name': 'x', 'memberships': <Object>[]}).organizations, isEmpty);
  });

  testWidgets('a supervisor of an organisation, with no school, gets the statistics entry on the home screen', (tester) async {
    const profile = Profile(userId: 'u', displayName: 'مشرف', memberships: [], organizations: [Organization(id: 'o1', name: 'جمعية النور')]);
    await tester.pumpWidget(ProviderScope(
      overrides: [isWebProvider.overrideWithValue(false)],
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: const Scaffold(body: HomeScreen(session: Ready(profile, null))),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('open_org_stats_o1')), findsOneWidget);
    expect(find.byKey(const Key('open_admin')), findsNothing);
  });
}
