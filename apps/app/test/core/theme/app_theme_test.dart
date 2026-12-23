import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/app.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';

import '../../features/auth/fake_auth.dart';

void main() {
  test('uses the approved brand palette', () {
    final theme = buildAppTheme();
    expect(theme.colorScheme.primary, const Color(0xFF3F6B55));
    expect(theme.colorScheme.error, const Color(0xFFB5473F));
    expect(theme.scaffoldBackgroundColor, const Color(0xFFF5EFE3));
    expect(theme.appBarTheme.backgroundColor, const Color(0xFF2B4A3B));
    expect(AppColors.text, const Color(0xFF1F2A24));
    expect(AppColors.warning, const Color(0xFFC98A2B));
  });

  test('uses the bundled Cairo font, never a network font', () {
    expect(buildAppTheme().textTheme.bodyMedium!.fontFamily, 'Cairo');
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final weight in ['Regular', 'SemiBold', 'Bold']) {
      expect(pubspec, contains('assets/fonts/Cairo-$weight.ttf'));
      expect(File('assets/fonts/Cairo-$weight.ttf').existsSync(), isTrue);
    }
  });

  testWidgets('tab titles are readable on the dark green bar', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: DefaultTabController(
        length: 2,
        child: Scaffold(appBar: AppBar(bottom: const TabBar(tabs: [Tab(text: 'a'), Tab(text: 'b')]))),
      ),
    ));
    double contrast(String title) {
      final shown = DefaultTextStyle.of(tester.element(find.text(title))).style.color!;
      final ink = Color.alphaBlend(shown, AppColors.primaryDark).computeLuminance();
      return (ink + 0.05) / (AppColors.primaryDark.computeLuminance() + 0.05);
    }

    // WCAG AA for normal text.
    expect(contrast('a'), greaterThanOrEqualTo(4.5));
    expect(contrast('b'), greaterThanOrEqualTo(4.5));
  });

  testWidgets('buttons are large enough for an older teacher', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(body: Center(child: FilledButton(onPressed: () {}, child: const Text('x')))),
      ),
    );
    expect(tester.getSize(find.byType(FilledButton)).height, greaterThanOrEqualTo(52));
  });

  testWidgets('home shows the logo and Arabic name, right to left', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: Device().overrides(), child: const QuranSchoolApp()));
    await tester.pumpAndSettle();
    final name = find.text('المدرسة القرآنية');
    expect(name, findsOneWidget);
    expect(Directionality.of(tester.element(name)), TextDirection.rtl);
    expect(
      find.byWidgetPredicate((w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == 'assets/images/logo_app_mark.png'),
      findsOneWidget,
    );
  });
}
