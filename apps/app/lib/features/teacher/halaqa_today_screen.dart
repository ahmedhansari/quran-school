import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database_providers.dart';
import '../../core/sync/event_recorder.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../sync/sync_providers.dart';
import 'attendance_screen.dart';
import 'halaqa_repository.dart';
import 'plan_screen.dart';
import 'recitation_sheet.dart';

export 'halaqa_repository.dart' show clockProvider;

/// Today's halaqa: every student with what is expected or was recited.
class HalaqaTodayScreen extends ConsumerWidget {
  const HalaqaTodayScreen({super.key, required this.halaqaId});
  final String halaqaId;

  Future<void> _record(BuildContext context, WidgetRef ref, HalaqaToday halaqa, StudentToday student) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final mushaf = halaqa.mushaf;
    final editionId = halaqa.editionId;
    if (mushaf == null || editionId == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.mushafMissing)));
      return;
    }
    final input = await showModalBottomSheet<RecitationInput>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheet) => RecitationSheet(
        student: student,
        mushaf: mushaf,
        onPlan: () {
          Navigator.pop(sheet);
          Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => PlanScreen(student: student, mushaf: mushaf)),
          );
        },
      ),
    );
    if (input == null) return;
    final db = (await ref.read(localDatabaseProvider.future))!;
    await EventRecorder(db, clock: ref.read(clockProvider)).recitation(
      studentId: student.id,
      halaqaId: halaqaId,
      type: input.corrects == null ? input.type : 'correction',
      correctsEventId: input.corrects,
      from: input.range.from,
      to: input.range.to,
      grade: input.grade,
      errorTags: input.errorTags,
      editionId: editionId,
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.recitationSaved(student.name))));
    // Send now if possible; the outbox keeps it otherwise.
    final sync = ref.read(syncNowProvider);
    if (sync != null) unawaited(sync());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final halaqa = ref.watch(halaqaTodayProvider(halaqaId));
    final value = halaqa.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(value?.name ?? ''),
        actions: [
          IconButton(
            key: const Key('open-attendance'),
            tooltip: l10n.attendanceTitle,
            icon: const Icon(Icons.how_to_reg),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => AttendanceScreen(halaqaId: halaqaId)),
            ),
          ),
        ],
      ),
      body: value == null
          ? const Center(child: CircularProgressIndicator())
          : value.students.isEmpty
              ? Center(child: Text(l10n.noStudents))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: value.students.length,
                  itemBuilder: (context, index) {
                    final student = value.students[index];
                    final mushaf = value.mushaf;
                    final last = student.today.lastOrNull;
                    final next = student.suggestions['new'];
                    final subtitle = mushaf == null
                        ? l10n.mushafMissing
                        : last != null
                            ? l10n.recitedRange(mushaf.describe(last.range), last.grade)
                            : student.attendance == 'absent'
                                ? l10n.attendanceAbsent
                                : student.plan == null
                                ? l10n.noPlan
                                : next == null
                                    ? l10n.noSuggestion
                                    : l10n.suggestedRange(mushaf.describe(next));
                    return Card(
                      child: ListTile(
                        title: Text(student.name),
                        subtitle: Text(subtitle),
                        leading: Icon(
                          last == null ? Icons.radio_button_unchecked : Icons.check_circle,
                          color: last == null ? AppColors.accent : AppColors.success,
                        ),
                        onTap: () => _record(context, ref, value, student),
                      ),
                    );
                  },
                ),
    );
  }
}
