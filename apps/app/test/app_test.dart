import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/app.dart';

import 'features/auth/fake_auth.dart';

void main() {
  testWidgets('QuranSchoolApp boots with ProviderScope and GoRouter', (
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

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
