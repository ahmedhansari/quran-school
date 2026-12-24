import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/flags/feature_flags.dart';
import '../modules/guardian_modules.dart';
import '../modules/messaging_screens.dart';
import '../modules/transfers_screens.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'child_screen.dart';
import 'guardian_repository.dart';
import 'notifications_screen.dart';
import 'remote_view.dart';

/// The guardian's part of the home page: their children and their notifications.
class GuardianHome extends ConsumerWidget {
  const GuardianHome({super.key, this.schoolId});
  final String? schoolId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.myChildrenTitle, style: Theme.of(context).textTheme.titleMedium),
        RemoteView(
          value: ref.watch(childrenProvider),
          onRetry: () => ref.invalidate(childrenProvider),
          builder: (children) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (children.isEmpty) Text(l10n.noChildren),
              if (schoolId != null && (ref.watch(enabledFeaturesProvider(schoolId!)).value?.contains('transfers') ?? false))
                for (final child in children) GuardianTransferTile(studentId: child['id'] as String, name: child['full_name'] as String),
              for (final child in children)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(child['full_name'] as String),
                    subtitle: child['halaqa_name'] == null ? null : Text(child['halaqa_name'] as String),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => ChildScreen(studentId: child['id'] as String, name: child['full_name'] as String, schoolId: schoolId),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        OutlinedButton.icon(
          key: const Key('open-notifications'),
          onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const NotificationsScreen())),
          icon: const Icon(Icons.notifications_outlined),
          label: Text(l10n.notificationsTitle),
        ),
        const SizedBox(height: 12),
        if (schoolId != null && (ref.watch(enabledFeaturesProvider(schoolId!)).value?.contains('messaging') ?? false))
          OutlinedButton.icon(
            key: const Key('open_messaging'),
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ThreadsScreen(canStart: true))),
            icon: const Icon(Icons.forum_outlined),
            label: Text(l10n.messagingTitle),
          ),
        if (schoolId != null && (ref.watch(enabledFeaturesProvider(schoolId!)).value?.contains('external_notifications') ?? false))
          const WhatsAppConsentTile(),
      ],
    );
  }
}
