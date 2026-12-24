import 'l10n/delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_school_app/core/api/update_required_screen.dart';
import 'package:quran_school_app/core/api/update_required_state.dart';
import 'package:quran_school_app/core/auth/session_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:quran_school_app/core/db/database_providers.dart';
import 'package:quran_school_app/core/push/push_service.dart';
import 'package:quran_school_app/features/auth/auth_gate.dart';
import 'package:quran_school_app/features/auth/idle_sign_out.dart';
import 'package:quran_school_app/features/teacher/halaqa_today_screen.dart';
import 'package:quran_school_app/core/theme/app_theme.dart';
import 'package:quran_school_app/features/sync/sync_providers.dart';
import 'package:quran_school_app/features/sync/sync_status_screen.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  // Signing out or locking sends every page back to the gate.
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);
  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) => state.matchedLocation != '/' && ref.read(sessionProvider) is! Ready ? '/' : null,
    routes: [
      GoRoute(path: '/', builder: (context, state) => const AuthGate()),
      GoRoute(path: '/sync', builder: (context, state) => const SyncStatusScreen()),
      GoRoute(path: '/halaqa/:id', builder: (context, state) => HalaqaTodayScreen(halaqaId: state.pathParameters['id']!)),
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
    ref.watch(pushRegistrationProvider);
    final updateRequired = ref.watch(appUpdateRequiredProvider);
    return MaterialApp.router(
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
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
        // NFR-018: shared computers ask for the password again after a quiet quarter hour.
        return IdleSignOut(
          enabled: (ref.watch(isWebProvider) || defaultTargetPlatform == TargetPlatform.windows) && ref.watch(sessionProvider) is Ready,
          onIdle: () => ref.read(sessionProvider.notifier).expire(),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
