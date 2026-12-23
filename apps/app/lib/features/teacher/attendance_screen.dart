import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database_providers.dart';
import '../../core/sync/event_recorder.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../sync/sync_providers.dart';
import 'attendance_repository.dart';

/// Roll call: everyone is present until tapped. Nothing is recorded before saving.
class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key, required this.halaqaId});
  final String halaqaId;

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  /// Unsaved taps, per (student, session).
  final _changes = <(String, int), String>{};
  int? _slot;
  bool _saving = false;

  Future<void> _save(AttendanceDay day, int slot) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    final db = (await ref.read(localDatabaseProvider.future))!;
    final recorder = EventRecorder(db, clock: ref.read(clockProvider));
    await db.transaction(() async {
      for (final student in day.students) {
        final key = (student.id, slot);
        final status = _changes[key] ?? day.recorded[key] ?? 'present';
        if (status == day.recorded[key]) continue;
        await recorder.attendance(
          studentId: student.id,
          halaqaId: widget.halaqaId,
          sessionDate: day.date,
          sessionSlot: slot,
          status: status,
        );
      }
    });
    // Send now if possible; the outbox keeps it otherwise.
    final sync = ref.read(syncNowProvider);
    if (sync != null) unawaited(sync());
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.attendanceSaved)));
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final day = ref.watch(attendanceDayProvider(widget.halaqaId)).value;
    if (day == null) return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));

    final slot = _slot ?? day.slot;
    String statusOf(String id) => _changes[(id, slot)] ?? day.recorded[(id, slot)] ?? 'present';
    int count(String status) => day.students.where((s) => statusOf(s.id) == status).length;
    final look = {
      'present': (l10n.attendancePresent, Icons.check_circle, AppColors.success),
      'absent': (l10n.attendanceAbsent, Icons.cancel, Theme.of(context).colorScheme.error),
      'late': (l10n.attendanceLate, Icons.schedule, AppColors.accent),
      'excused': (l10n.attendanceExcused, Icons.info, AppColors.primary),
    };

    return Scaffold(
      appBar: AppBar(title: Text('${l10n.attendanceTitle}: ${day.name}')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text(MaterialLocalizations.of(context).formatFullDate(DateTime.parse(day.date))),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: [
                    ButtonSegment(value: 1, label: Text(l10n.sessionFirst)),
                    ButtonSegment(value: 2, label: Text(l10n.sessionSecond)),
                  ],
                  selected: {slot},
                  onSelectionChanged: (s) => setState(() => _slot = s.first),
                ),
                const SizedBox(height: 8),
                Text(l10n.attendanceSummary(count('present'), count('absent'), count('late'), count('excused'))),
              ],
            ),
          ),
          Expanded(
            child: day.students.isEmpty
                ? Center(child: Text(l10n.noStudents))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: day.students.length,
                    itemBuilder: (context, index) {
                      final student = day.students[index];
                      final status = statusOf(student.id);
                      final (label, icon, color) = look[status]!;
                      return Card(
                        child: ListTile(
                          key: Key('attendance-${student.id}'),
                          title: Text(student.fullName),
                          leading: Icon(icon, color: color),
                          trailing: Text(label, style: TextStyle(color: color)),
                          onTap: () => setState(() => _changes[(student.id, slot)] =
                              attendanceStatuses[(attendanceStatuses.indexOf(status) + 1) % attendanceStatuses.length]),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('all-present'),
                      onPressed: () => setState(() {
                        for (final s in day.students) {
                          _changes[(s.id, slot)] = 'present';
                        }
                      }),
                      child: Text(l10n.allPresent),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const Key('save-attendance'),
                      onPressed: _saving || day.students.isEmpty ? null : () => _save(day, slot),
                      child: Text(l10n.saveButton),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
