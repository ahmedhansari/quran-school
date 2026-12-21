import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_school_app/core/api/update_required_screen.dart';
import 'package:quran_school_app/core/api/update_required_state.dart';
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
              child: Text(l10n.appTitle),
            ),
          );
        },
      ),
    ],
  );
});

class QuranSchoolApp extends ConsumerWidget {
  const QuranSchoolApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final updateRequired = ref.watch(appUpdateRequiredProvider);
    return MaterialApp.router(
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Cairo',
        fontFamilyFallback: const ['Noto Sans Arabic', 'Tahoma', 'Arial'],
      ),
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
