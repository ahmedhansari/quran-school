import '../modules/notes_screen.dart';
import '../../core/flags/feature_flags.dart';
import '../modules/guardian_modules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'guardian_repository.dart';
import 'progress_chart.dart';
import 'remote_view.dart';

class ChildScreen extends ConsumerWidget {
  const ChildScreen({super.key, required this.studentId, required this.name, this.schoolId});
  final String? schoolId;
  final String studentId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(name),
          actions: [
            if (schoolId != null && (ref.watch(enabledFeaturesProvider(schoolId!)).value?.contains('notes') ?? false))
              IconButton(
                key: const Key('open_child_notes'),
                tooltip: l10n.notesTitle,
                icon: const Icon(Icons.notes),
                onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => NotesScreen(studentId: studentId, name: name, canWrite: false, guardian: true))),
              ),
            if (schoolId != null && (ref.watch(enabledFeaturesProvider(schoolId!)).value?.contains('exams') ?? false))
              IconButton(
                key: const Key('open_child_exams'),
                tooltip: l10n.examsGuardianTitle,
                icon: const Icon(Icons.fact_check_outlined),
                onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ChildExamsScreen(studentId: studentId, name: name))),
              ),
          ],
          bottom: TabBar(tabs: [Tab(text: l10n.timelineTab), Tab(text: l10n.progressTab)]),
        ),
        body: TabBarView(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: RemoteView(
                value: ref.watch(timelineProvider(studentId)),
                onRetry: () => ref.invalidate(timelineProvider(studentId)),
                builder: (days) => days.isEmpty
                    ? Center(child: Text(l10n.noRecords))
                    : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final day in days) _DayCard(day)]),
              ),
            ),
            SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: RemoteView(
                value: ref.watch(childProgressProvider(studentId)),
                onRetry: () => ref.invalidate(childProgressProvider(studentId)),
                builder: (progress) => ProgressView(progress),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard(this.day);
  final Json day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final status = {
      'present': l10n.attendancePresent,
      'absent': l10n.attendanceAbsent,
      'late': l10n.attendanceLate,
      'excused': l10n.attendanceExcused,
    };
    final types = {'new': l10n.typeNew, 'minor_review': l10n.typeMinor, 'major_review': l10n.typeMajor};
    final tags = {'hifz': l10n.tagHifz, 'tajweed': l10n.tagTajweed, 'tashkeel': l10n.tagTashkeel, 'hesitation': l10n.tagHesitation};

    String range(Json r) {
      final from = r['from_surah_name'] ?? r['from_surah'];
      final to = r['to_surah_name'] ?? r['to_surah'];
      return r['from_surah'] == r['to_surah']
          ? '$from ${r['from_ayah']}–${r['to_ayah']}'
          : '$from ${r['from_ayah']} – $to ${r['to_ayah']}';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(MaterialLocalizations.of(context).formatFullDate(DateTime.parse(day['date'] as String)), style: text.titleSmall),
            Wrap(
              spacing: 8,
              children: [for (final a in rowsOf(day['attendance'])) Chip(label: Text(status[a['status']] ?? ''))],
            ),
            for (final r in rowsOf(day['recitations']))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.recitationLine(types[r['type']] ?? '', range(r))),
                subtitle: Text([
                  l10n.gradeValue(r['grade'] as int),
                  for (final t in (r['error_tags'] as List? ?? const [])) tags[t] ?? '',
                  if (r['note'] != null) r['note'] as String,
                ].join(' · ')),
              ),
          ],
        ),
      ),
    );
  }
}
