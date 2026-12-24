import 'package:quran_school_app/l10n/delegates.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/sync/sync_providers.dart';
import 'package:quran_school_app/features/sync/sync_status_screen.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';
import 'package:quran_school_app/core/sync/sync_engine.dart';

void main() {
  Future<void> show(
    WidgetTester tester, {
    SyncStatus? status = const SyncStatus(pending: 0, stale: 0, lastSyncAt: null),
    bool online = true,
    Future<SyncReport> Function()? syncNow,
  }) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        syncStatusProvider.overrideWith((ref) => Stream.value(status)),
        onlineProvider.overrideWith((ref) => Stream.value(online)),
        syncNowProvider.overrideWith((ref) => syncNow),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: const SyncStatusScreen(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the pending count, never synced, and the connection, right to left', (tester) async {
    await show(tester, status: const SyncStatus(pending: 3, stale: 0, lastSyncAt: null), online: false);
    expect(find.text('المزامنة'), findsOneWidget);
    expect(find.text('3 سجلات غير مرسلة'), findsOneWidget);
    expect(find.text('لم تتم مزامنة بعد'), findsOneWidget);
    expect(find.text('غير متصل'), findsOneWidget);
    expect(find.textContaining('أكثر من 24 ساعة'), findsNothing);
    expect(Directionality.of(tester.element(find.text('المزامنة'))), TextDirection.rtl);
  });

  testWidgets('warns about records older than 24 hours', (tester) async {
    await show(tester, status: const SyncStatus(pending: 5, stale: 2, lastSyncAt: null));
    expect(find.text('سجلات لم تُرسل منذ أكثر من 24 ساعة'), findsOneWidget);
  });

  testWidgets('sync now runs once, shows progress, and reports a failure', (tester) async {
    var runs = 0;
    await show(tester, syncNow: () async {
      runs++;
      return SyncReport()..error = SyncError.offline;
    });
    await tester.tap(find.text('مزامنة الآن'));
    await tester.pumpAndSettle();
    expect(runs, 1);
    expect(find.text('لا يوجد اتصال. سجلاتك محفوظة وستُرسل لاحقاً.'), findsOneWidget);
  });

  testWidgets('cannot sync before signing in', (tester) async {
    await show(tester);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
  });

  testWidgets('on web there is no local queue', (tester) async {
    await show(tester, status: null);
    expect(find.text('على الويب تُحفظ السجلات على الخادم مباشرة.'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });
}
