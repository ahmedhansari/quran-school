import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/session_controller.dart';
import '../../core/db/database_providers.dart';
import '../../core/flags/feature_flags.dart';
import '../../l10n/app_localizations.dart';
import '../admin/admin_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../guardian/guardian_home.dart';
import '../modules/exams_screens.dart';
import '../modules/messaging_screens.dart';
import '../modules/modules_screen.dart';
import '../modules/org_stats_screen.dart';
import '../platform_admin/platform_screen.dart';
import '../sync/sync_providers.dart';
import '../teacher/halaqa_repository.dart';
import 'auth_widgets.dart';

/// Landing page after sign in, until the role's own screens are built.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.session});
  final Ready session;

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = ref.read(sessionProvider.notifier);
    final pending = await controller.signOut();
    if (pending == 0 || !context.mounted) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.signOutConfirmTitle),
        content: Text(l10n.signOutConfirmMessage(pending)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancelButton)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.signOutAndDiscardButton)),
        ],
      ),
    );
    if (discard == true) await controller.signOut(discardPending: true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final role = session.membership?.role;
    final appOnly = ref.watch(isWebProvider) && (role == 'teacher' || role == 'guardian');
    // The daily record is a non-core module: hidden until the school's switch is on.
    final syncs = !ref.watch(isWebProvider) && (role == 'teacher' || role == 'school_admin') && ref.watch(featureEnabledProvider(Features.dailyRecord));

    return AuthScaffold(
      children: [
        if (appOnly) ...[
          Text(l10n.webRedirectTitle, textAlign: TextAlign.center, style: text.headlineSmall),
          Text(l10n.webRedirectMessage, textAlign: TextAlign.center),
        ] else ...[
          Text(session.profile.displayName, textAlign: TextAlign.center, style: text.headlineSmall),
          if (session.membership != null) ...[
            Text(session.membership!.schoolName, textAlign: TextAlign.center, style: text.titleMedium),
            Text(roleName(l10n, session.membership!.role), textAlign: TextAlign.center),
          ] else
            Text(l10n.noSchoolMessage, textAlign: TextAlign.center),
        ],
        const SizedBox(height: 24),
        if (role == 'guardian' && !appOnly && ref.watch(featureEnabledProvider(Features.guardianPortal))) GuardianHome(schoolId: session.membership?.schoolId),
        if (session.profile.isPlatformAdmin) ...[
          FilledButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const PlatformScreen())),
            icon: const Icon(Icons.apartment_outlined),
            label: Text(l10n.platformTitle),
          ),
          const SizedBox(height: 12),
        ],
        if (role == 'school_admin' || role == 'supervisor') ...[
          FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => DashboardScreen(schoolId: session.membership!.schoolId)),
            ),
            icon: const Icon(Icons.insights_outlined),
            label: Text(l10n.dashboardTitle),
          ),
          const SizedBox(height: 12),
        ],
        for (final org in session.profile.organizations) ...[
          FilledButton.tonalIcon(
            key: Key('open_org_stats_${org.id}'),
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => OrgStatsScreen(organizationId: org.id))),
            icon: const Icon(Icons.insights_outlined),
            label: Text('${l10n.orgStatsTitle}: ${org.name}'),
          ),
          const SizedBox(height: 12),
        ],
        if (role == 'school_admin') ...[
          FilledButton.tonalIcon(
            key: const Key('open_admin'),
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AdminScreen(schoolId: session.membership!.schoolId))),
            icon: const Icon(Icons.manage_accounts_outlined),
            label: Text(l10n.adminTitle),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            key: const Key('open_modules'),
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ModulesScreen(schoolId: session.membership!.schoolId))),
            icon: const Icon(Icons.extension_outlined),
            label: Text(l10n.modulesTitle),
          ),
          const SizedBox(height: 12),
        ],
        if (role == 'teacher' && (ref.watch(enabledFeaturesProvider(session.membership!.schoolId)).value?.contains('messaging') ?? false)) ...[
          FilledButton.tonalIcon(
            key: const Key('open_messaging'),
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ThreadsScreen(canStart: false))),
            icon: const Icon(Icons.forum_outlined),
            label: Text(l10n.messagingTitle),
          ),
          const SizedBox(height: 12),
        ],
        if ((role == 'teacher' || role == 'supervisor') &&
            (ref.watch(enabledFeaturesProvider(session.membership!.schoolId)).value?.contains('exams') ?? false)) ...[
          FilledButton.tonalIcon(
            key: const Key('open_my_exams'),
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const MyExamsScreen())),
            icon: const Icon(Icons.fact_check_outlined),
            label: Text(l10n.examsMyTitle),
          ),
          const SizedBox(height: 12),
        ],
        // US3: records waiting more than a day must not go unnoticed.
        if (syncs && (ref.watch(syncStatusProvider).value?.stale ?? 0) > 0)
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: ListTile(
              leading: const Icon(Icons.warning_amber),
              title: Text(l10n.staleBanner(ref.watch(syncStatusProvider).value!.stale)),
              onTap: () => context.push('/sync'),
            ),
          ),
        if (syncs) const _Halaqat(),
        if (syncs)
          OutlinedButton.icon(
            onPressed: () => context.push('/sync'),
            icon: const Icon(Icons.sync),
            label: Text(l10n.syncTitle),
          ),
        TextButton(onPressed: () => _signOut(context, ref), child: Text(l10n.signOutButton)),
      ],
    );
  }
}

class _Halaqat extends ConsumerWidget {
  const _Halaqat();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final halaqat = ref.watch(halaqatProvider).value;
    if (halaqat == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.myHalaqatTitle, style: Theme.of(context).textTheme.titleMedium),
        if (halaqat.isEmpty) Text(l10n.noHalaqat),
        for (final h in halaqat)
          Card(
            child: ListTile(
              leading: const Icon(Icons.groups_outlined),
              title: Text(h.name),
              onTap: () => context.push('/halaqa/${h.id}'),
            ),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}
