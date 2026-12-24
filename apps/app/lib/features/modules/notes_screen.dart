import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../admin/admin_form.dart';
import 'module_api.dart';

typedef _NotesKey = ({String studentId, bool guardian});

final notesProvider = FutureProvider.autoDispose.family<List<Json>, _NotesKey>((ref, k) async {
  final data = k.guardian ? await apiGet(ref, '/guardian/children/${k.studentId}/notes') : await apiGet(ref, '/notes', {'student_id': k.studentId});
  return rowsOf((data as Map)['items']);
}, retry: (_, _) => null);

/// The notes on one student. Text notes are written here; a voice note is recorded on the device and is listed with
/// its length, and the recording is fetched only on request (the server checks the right to it each time).
class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key, required this.studentId, required this.name, required this.canWrite, this.guardian = false});
  final String studentId;
  final String name;
  final bool canWrite;
  final bool guardian;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final key = (studentId: studentId, guardian: guardian);
    return Scaffold(
      appBar: AppBar(title: Text('${l10n.notesTitle}: $name')),
      floatingActionButton: canWrite
          ? FloatingActionButton(
              key: const Key('note_add'),
              child: const Icon(Icons.add),
              onPressed: () async {
                final v = await showAdminForm(context, l10n.notesAdd, [FormItem('body', l10n.notesBody)]);
                if (v == null || !context.mounted) return;
                await sendChange(
                  context,
                  ref,
                  (api) => api.post('/notes', data: {'id': newEventId(), 'student_id': studentId, 'body': v['body']!.trim(), 'recorded_at': DateTime.now().toUtc().toIso8601String()}),
                  reload: [notesProvider(key)],
                );
              },
            )
          : null,
      body: Loaded<List<Json>>(ref.watch(notesProvider(key)), (items) {
        if (items.isEmpty) return Center(child: Text(l10n.notesNone));
        return ListView(children: [
          for (final n in items)
            ListTile(
              leading: Icon(n['kind'] == 'audio' ? Icons.mic_none : Icons.notes),
              title: Text(n['kind'] == 'audio' ? (n['audio_available'] == true ? '${l10n.notesAudio} · ${n['audio_seconds']}s' : l10n.notesAudioGone) : (n['body'] as String? ?? '')),
              subtitle: Text((n['recorded_at'] as String).substring(0, 10), textDirection: TextDirection.ltr),
            ),
        ]);
      }),
    );
  }
}
