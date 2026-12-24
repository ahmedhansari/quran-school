import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'module_api.dart';

final childExamsProvider = FutureProvider.autoDispose.family<List<Json>, String>(
    (ref, id) async => rowsOf((await apiGet(ref, '/guardian/children/$id/exams') as Map)['items']),
    retry: (_, _) => null);

final whatsappConsentProvider = FutureProvider.autoDispose<bool>((ref) async {
  final items = rowsOf((await apiGet(ref, '/guardian/channel-consents') as Map)['items']);
  return items.any((c) => c['channel'] == 'whatsapp' && c['granted'] == true);
}, retry: (_, _) => null);

/// A child's exam results: the score and the outcome, never a comparison with the teacher's grades.
class ChildExamsScreen extends ConsumerWidget {
  const ChildExamsScreen({super.key, required this.studentId, required this.name});
  final String studentId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text('${l10n.examsGuardianTitle}: $name')),
      body: Loaded<List<Json>>(ref.watch(childExamsProvider(studentId)), (items) {
        if (items.isEmpty) return Center(child: Text(l10n.examsNoResults));
        return ListView(children: [
          for (final r in items)
            ListTile(
              title: Text('${r['score']} / 100'),
              subtitle: Text((r['recorded_at'] as String).substring(0, 10), textDirection: TextDirection.ltr),
              trailing: Text(r['outcome'] == 'pass' ? l10n.examsPass : l10n.examsRetry),
            ),
        ]);
      }),
    );
  }
}

/// The guardian's own choice to also get the absence notice on WhatsApp. Off until they turn it on.
class WhatsAppConsentTile extends ConsumerWidget {
  const WhatsAppConsentTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final on = ref.watch(whatsappConsentProvider).value ?? false;
    return SwitchListTile(
      title: Text(l10n.whatsappConsentTitle),
      value: on,
      onChanged: (v) => sendChange(context, ref, (api) => api.put('/guardian/channel-consents/whatsapp', data: {'granted': v}), reload: [whatsappConsentProvider]),
    );
  }
}
