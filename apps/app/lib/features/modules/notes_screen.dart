import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/flags/feature_flags.dart';
import '../../l10n/app_localizations.dart';
import '../admin/admin_form.dart';
import 'module_api.dart';
import 'voice_recorder.dart';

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
      appBar: AppBar(title: Text('${l10n.notesTitle}: $name'), actions: [
        if (canWrite)
          IconButton(
            key: const Key('note_voice'),
            tooltip: l10n.voiceTitle,
            icon: const Icon(Icons.mic_none),
            onPressed: () => showDialog<void>(context: context, builder: (_) => VoiceNoteDialog(studentId: studentId)),
          ),
      ]),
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

/// The way into a student's notes from the teacher's student screen. Not on the recitation sheet, so the
/// three-tap budget of recording (rule 10) is untouched. Shown only when the school switched notes on.
class NotesAction extends ConsumerWidget {
  const NotesAction({super.key, required this.schoolId, required this.studentId, required this.name});
  final String? schoolId;
  final String studentId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (schoolId == null || !(ref.watch(enabledFeaturesProvider(schoolId!)).value?.contains('notes') ?? false)) return const SizedBox.shrink();
    return IconButton(
      key: const Key('open_student_notes'),
      tooltip: AppLocalizations.of(context)!.notesTitle,
      icon: const Icon(Icons.notes),
      onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => NotesScreen(studentId: studentId, name: name, canWrite: true))),
    );
  }
}

/// Records up to a minute, then sends. The recording stays in memory until it has gone; a failed send keeps it, and the
/// retry carries the same id, so it cannot be stored twice.
class VoiceNoteDialog extends ConsumerStatefulWidget {
  const VoiceNoteDialog({super.key, required this.studentId});
  final String studentId;

  @override
  ConsumerState<VoiceNoteDialog> createState() => _VoiceNoteDialogState();
}

enum _Voice { idle, recording, recorded }

class _VoiceNoteDialogState extends ConsumerState<VoiceNoteDialog> {
  static const _max = 60;
  final _id = newEventId();
  final _recordedAt = DateTime.now().toUtc().toIso8601String();
  _Voice _state = _Voice.idle;
  VoiceTake? _take;
  Timer? _timer;
  int _elapsed = 0;
  bool _denied = false;
  bool _busy = false;

  @override
  void dispose() {
    _timer?.cancel();
    if (_state == _Voice.recording) unawaited(ref.read(voiceRecorderProvider).cancel());
    super.dispose();
  }

  Future<void> _start() async {
    final ok = await ref.read(voiceRecorderProvider).start();
    if (!mounted) return;
    if (!ok) {
      setState(() => _denied = true);
      return;
    }
    setState(() {
      _denied = false;
      _state = _Voice.recording;
      _elapsed = 0;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _elapsed++);
      if (_elapsed >= _max) unawaited(_stop());
    });
  }

  Future<void> _stop() async {
    _timer?.cancel();
    final take = await ref.read(voiceRecorderProvider).stop();
    if (!mounted) return;
    setState(() {
      _take = take;
      _state = take == null ? _Voice.idle : _Voice.recorded;
    });
  }

  Future<void> _send() async {
    final take = _take!;
    setState(() => _busy = true);
    final ok = await sendChange(
      context,
      ref,
      (api) => api.post(
        '/notes/audio',
        data: FormData.fromMap({
          'id': _id,
          'student_id': widget.studentId,
          'seconds': take.seconds,
          'recorded_at': _recordedAt,
          'file': MultipartFile.fromBytes(take.bytes, filename: 'note.m4a', contentType: DioMediaType.parse(take.mime)),
        }),
      ),
      reload: [notesProvider((studentId: widget.studentId, guardian: false))],
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.voiceTitle),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('$_elapsed / $_max', textDirection: TextDirection.ltr),
        Text(l10n.voiceMax, style: Theme.of(context).textTheme.bodySmall),
        if (_denied) Text(l10n.voiceNoPermission),
      ]),
      actions: [
        TextButton(key: const Key('voice_discard'), onPressed: _busy ? null : () => Navigator.pop(context), child: Text(l10n.voiceDiscard)),
        if (_state == _Voice.idle) FilledButton(key: const Key('voice_record'), onPressed: _start, child: Text(l10n.voiceRecord)),
        if (_state == _Voice.recording) FilledButton(key: const Key('voice_stop'), onPressed: _stop, child: Text(l10n.voiceStop)),
        if (_state == _Voice.recorded) FilledButton(key: const Key('voice_send'), onPressed: _busy ? null : _send, child: Text(l10n.voiceSend)),
      ],
    );
  }
}
