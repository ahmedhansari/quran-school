import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_school_app/core/api/update_required_screen.dart';
import 'package:quran_school_app/core/api/update_required_state.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/sync/sync_providers.dart';
import 'package:quran_school_app/features/sync/sync_status_screen.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) {
          final l10n = AppLocalizations.of(context)!;
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/logo_app_mark.png', width: 144, height: 144),
                  const SizedBox(height: 16),
                  Text(l10n.appTitle, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/sync'),
                    icon: const Icon(Icons.sync),
                    label: Text(l10n.syncTitle),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      GoRoute(path: '/sync', builder: (context, state) => const SyncStatusScreen()),
    ],
  );
});

class QuranSchoolApp extends ConsumerWidget {
  const QuranSchoolApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    // Keeps automatic sync running once a school is signed in.
    ref.watch(syncSchedulerProvider);
    final updateRequired = ref.watch(appUpdateRequiredProvider);
    return MaterialApp.router(
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      theme: buildAppTheme(),
      builder: (context, child) {
        if (updateRequired != null) {
          return UpdateRequiredScreen(
            state: updateRequired,
            onRetry: () {
              ref.read(appUpdateRequiredProvider.notifier).clear();
            },
          );
        }
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
