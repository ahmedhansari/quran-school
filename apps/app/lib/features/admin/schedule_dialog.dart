import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../guardian/guardian_repository.dart' show Json;
import 'admin_form.dart';

final _time = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

/// The weekly sessions of one halaqa (FR-040): the attendance screen picks the nearest one. Null = unchanged.
Future<List<Json>?> showScheduleDialog(BuildContext context, List<Json> sessions) =>
    showDialog<List<Json>>(context: context, builder: (_) => _Schedule(sessions));

class _Schedule extends StatefulWidget {
  const _Schedule(this.sessions);
  final List<Json> sessions;

  @override
  State<_Schedule> createState() => _ScheduleState();
}

class _ScheduleState extends State<_Schedule> {
  late final _sessions = [...widget.sessions];

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showAdminForm(context, l10n.addSession, [
      // Saturday first, as the study week runs here.
      FormItem('day', l10n.dayLabel, choices: {for (final d in const [6, 7, 1, 2, 3, 4, 5]) '$d': l10n.weekday('d$d')}, initial: '1'),
      FormItem('slot', l10n.sessionLabel,
          choices: {'1': l10n.sessionFirst, '2': l10n.sessionSecond},
          initial: _sessions.any((s) => s['day'] == 1 && s['slot'] == 1) ? '2' : '1'),
      FormItem('start_time', l10n.startTimeLabel, ltr: true, pattern: _time, patternError: l10n.timeFormatError),
    ]);
    if (values == null || !mounted) return;
    final day = int.parse(values['day']!);
    final slot = int.parse(values['slot']!);
    setState(() {
      _sessions
        // One time per day and session: the newest one wins.
        ..removeWhere((s) => s['day'] == day && s['slot'] == slot)
        ..add({'day': day, 'slot': slot, 'start_time': values['start_time']});
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.scheduleAction),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_sessions.isEmpty) Text(l10n.noSessions),
              for (final s in _sessions)
                ListTile(
                  title: Text('${l10n.weekday('d${s['day']}')} · ${s['slot'] == 2 ? l10n.sessionSecond : l10n.sessionFirst}'),
                  subtitle: Text('${s['start_time']}', textDirection: TextDirection.ltr),
                  trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => setState(() => _sessions.remove(s))),
                ),
              OutlinedButton.icon(
                key: const Key('add_session'),
                onPressed: _add,
                icon: const Icon(Icons.add),
                label: Text(l10n.addSession),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancelButton)),
        FilledButton(key: const Key('save_schedule'), onPressed: () => Navigator.pop(context, _sessions), child: Text(l10n.saveButton)),
      ],
    );
  }
}
