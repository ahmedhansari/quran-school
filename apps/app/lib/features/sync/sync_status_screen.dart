import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/sync/sync_engine.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'sync_providers.dart';

class SyncStatusScreen extends ConsumerStatefulWidget {
  const SyncStatusScreen({super.key});

  @override
  ConsumerState<SyncStatusScreen> createState() => _SyncStatusScreenState();
}

class _SyncStatusScreenState extends ConsumerState<SyncStatusScreen> {
  bool _busy = false;

  Future<void> _syncNow(Future<SyncReport> Function() run) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final report = await run();
    if (!mounted) return;
    setState(() => _busy = false);
    final message = switch (report.error) {
      SyncError.offline => l10n.syncErrorOffline,
      SyncError.disabled => l10n.syncErrorDisabled,
      SyncError.server => l10n.syncErrorServer,
      SyncError.pendingForOtherSchool => l10n.syncErrorOtherSchool,
      null => report.rejected > 0 ? l10n.syncRejected : l10n.syncDone,
    };
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final status = ref.watch(syncStatusProvider);
    final online = ref.watch(onlineProvider).value;
    final syncNow = ref.watch(syncNowProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncTitle)),
      body: status.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.syncErrorServer)),
        data: (value) {
          if (value == null) return Center(child: Text(l10n.syncWebNotice));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (value.stale > 0)
                Card(
                  color: AppColors.sand,
                  child: ListTile(
                    leading: const Icon(Icons.warning_amber, color: AppColors.warning),
                    title: Text(l10n.syncStaleWarning),
                    subtitle: Text(l10n.syncStaleHint),
                  ),
                ),
              Card(
                child: ListTile(
                  title: Text(l10n.syncPending(value.pending)),
                  subtitle: Text(l10n.syncPendingHint),
                ),
              ),
              Card(
                child: ListTile(
                  title: Text(l10n.syncLastTitle),
                  subtitle: Text(value.lastSyncAt == null ? l10n.syncNever : _format(value.lastSyncAt!)),
                ),
              ),
              if (online != null)
                Card(
                  child: ListTile(
                    leading: Icon(online ? Icons.wifi : Icons.wifi_off,
                        color: online ? AppColors.success : AppColors.warning),
                    title: Text(l10n.syncConnectionTitle),
                    subtitle: Text(online ? l10n.syncOnline : l10n.syncOffline),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: syncNow == null || _busy ? null : () => _syncNow(syncNow),
                child: _busy
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(l10n.syncNowButton),
              ),
            ],
          );
        },
      ),
    );
  }

  static String _format(DateTime time) {
    final t = time.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
  }
}
