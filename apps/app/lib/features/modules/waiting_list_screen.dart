import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../admin/admin_form.dart';
import 'module_api.dart';

final waitingProvider =
    FutureProvider.autoDispose<List<Json>>((ref) async => rowsOf((await apiGet(ref, '/waiting-list') as Map)['items']), retry: (_, _) => null);

/// Requests in the order they came. Decided ones stay in the list with their status.
class WaitingListScreen extends ConsumerWidget {
  const WaitingListScreen({super.key});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final v = await showAdminForm(context, l10n.addButton, [
      FormItem('student_name', l10n.waitingStudentName),
      FormItem('guardian_name', l10n.waitingGuardianName),
      FormItem('guardian_phone', l10n.phoneLabel, ltr: true, pattern: RegExp(r'^\+\d{8,15}$'), patternError: l10n.requiredField),
      FormItem('gender', l10n.genderLabel, choices: {'m': l10n.genderMale, 'f': l10n.genderFemale}),
    ]);
    if (v == null || !context.mounted) return;
    await sendChange(context, ref, (api) => api.post('/waiting-list', data: v), reload: [waitingProvider]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final status = {
      'waiting': l10n.waitingStatusWaiting,
      'accepted': l10n.waitingStatusAccepted,
      'rejected': l10n.waitingStatusRejected,
      'withdrawn': l10n.waitingStatusWithdrawn,
    };
    Future<void> decide(Json r, String action) => sendChange(context, ref, (api) => api.post('/waiting-list/${r['id']}/$action', data: <String, Object>{}), reload: [waitingProvider]);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.waitingListTitle)),
      floatingActionButton: FloatingActionButton(key: const Key('waiting_add'), onPressed: () => _add(context, ref), child: const Icon(Icons.add)),
      body: Loaded<List<Json>>(ref.watch(waitingProvider), (items) {
        if (items.isEmpty) return Center(child: Text(l10n.waitingNone));
        return ListView(children: [
          for (final r in items)
            ListTile(
              leading: r['rank'] == null ? null : CircleAvatar(child: Text('${r['rank']}')),
              title: Text(r['student_name'] as String),
              subtitle: Text('${r['guardian_name']} · ${status[r['status']] ?? r['status']}'),
              trailing: r['status'] != 'waiting'
                  ? null
                  : Wrap(spacing: 4, children: [
                      FilledButton(key: Key('accept_${r['id']}'), onPressed: () => decide(r, 'accept'), child: Text(l10n.waitingAccept)),
                      TextButton(key: Key('reject_${r['id']}'), onPressed: () => decide(r, 'reject'), child: Text(l10n.waitingReject)),
                    ]),
            ),
        ]);
      }),
    );
  }
}
