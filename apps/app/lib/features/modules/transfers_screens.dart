import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../admin/admin_form.dart';
import '../admin/admin_repository.dart' show adminErrorText;
import 'module_api.dart';

final transfersProvider =
    FutureProvider.autoDispose<List<Json>>((ref) async => rowsOf((await apiGet(ref, '/transfers') as Map)['items']), retry: (_, _) => null);

/// The school's side of a transfer: redeem the guardian's code, approve what leaves, complete what arrives.
class TransfersScreen extends ConsumerWidget {
  const TransfersScreen({super.key});

  Future<void> _redeem(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final v = await showAdminForm(context, l10n.transfersRedeem, [FormItem('code', l10n.transfersCode, ltr: true)]);
    if (v == null || !context.mounted) return;
    await sendChange(context, ref, (api) => api.post('/transfers/redeem', data: {'code': v['code']!.trim().toUpperCase()}), reload: [transfersProvider]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final status = {'claimed': l10n.transfersStatusClaimed, 'ready': l10n.transfersStatusReady, 'completed': l10n.transfersStatusCompleted};
    Future<void> act(Json t, String action) => sendChange(context, ref, (api) => api.post('/transfers/${t['id']}/$action', data: <String, Object>{}), reload: [transfersProvider]);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.transfersTitle)),
      floatingActionButton: FloatingActionButton(key: const Key('transfer_redeem'), onPressed: () => _redeem(context, ref), child: const Icon(Icons.vpn_key_outlined)),
      body: Loaded<List<Json>>(ref.watch(transfersProvider), (items) {
        if (items.isEmpty) return Center(child: Text(l10n.transfersNone));
        return ListView(children: [
          for (final t in items)
            ListTile(
              title: Text((t['student_name'] as String?) ?? (t['direction'] == 'incoming' ? l10n.transfersIncoming : l10n.transfersOutgoing)),
              subtitle: Text('${t['direction'] == 'incoming' ? l10n.transfersIncoming : l10n.transfersOutgoing} · ${status[t['status']] ?? t['status']}'),
              trailing: t['direction'] == 'outgoing' && t['status'] == 'claimed'
                  ? FilledButton(key: Key('approve_${t['id']}'), onPressed: () => act(t, 'approve'), child: Text(l10n.transfersApprove))
                  : t['direction'] == 'incoming' && t['status'] == 'ready'
                      ? FilledButton(key: Key('complete_${t['id']}'), onPressed: () => act(t, 'complete'), child: Text(l10n.transfersComplete))
                      : null,
            ),
        ]);
      }),
    );
  }
}

/// The guardian's consent is the start of every transfer (FR-014a): a one-time code for the new school.
class GuardianTransferTile extends ConsumerWidget {
  const GuardianTransferTile({super.key, required this.studentId, required this.name});
  final String studentId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return ListTile(
      key: Key('transfer_code_$studentId'),
      leading: const Icon(Icons.swap_horiz),
      title: Text(l10n.transfersGuardianButton),
      subtitle: Text(name),
      onTap: () async {
        try {
          final r = (await ref.read(apiClientProvider).post<Object?>('/guardian/children/$studentId/transfer-code', data: <String, Object>{})).data as Map;
          if (!context.mounted) return;
          await showDialog<void>(
            context: context,
            builder: (_) => AlertDialog(
              title: Text(l10n.transfersGuardianButton),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                SelectableText(r['code'] as String, textDirection: TextDirection.ltr, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(l10n.transfersCodeHelp),
              ]),
            ),
          );
        } on Object catch (e) {
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(adminErrorText(l10n, e))));
        }
      },
    );
  }
}
