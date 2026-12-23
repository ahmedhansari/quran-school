import 'package:material_ui/material_ui.dart';

import '../../core/progress/next_range.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'halaqa_repository.dart';
import 'range_editor.dart';

class RecitationInput {
  const RecitationInput({required this.type, required this.range, required this.grade, required this.errorTags, this.corrects});
  final String type;
  final Range range;
  final int grade;
  final List<String> errorTags;

  /// The event being corrected, if this is a correction.
  final String? corrects;
}

String typeName(AppLocalizations l10n, String type) => switch (type) {
      'minor_review' => l10n.typeMinor,
      'major_review' => l10n.typeMajor,
      _ => l10n.typeNew,
    };

/// Type, range, tags, then a grade. Touching a grade saves, so the default path
/// is two taps: the student, then the grade.
class RecitationSheet extends StatefulWidget {
  const RecitationSheet({super.key, required this.student, required this.mushaf, required this.onPlan});
  final StudentToday student;
  final MushafData mushaf;
  final VoidCallback onPlan;

  @override
  State<RecitationSheet> createState() => _RecitationSheetState();
}

class _RecitationSheetState extends State<RecitationSheet> {
  String _type = 'new';
  Range? _edited;
  final _tags = <String>{};
  TodayRecitation? _correcting;

  Range? get _range => _edited ?? _correcting?.range ?? widget.student.suggestions[_type];

  Future<void> _editRange() async {
    final range = await showDialog<Range>(context: context, builder: (_) => RangeEditor(mushaf: widget.mushaf, initial: _range));
    if (range != null && mounted) setState(() => _edited = range);
  }

  void _correct(TodayRecitation recitation) => setState(() {
        _correcting = recitation;
        _type = recitation.type;
        _edited = null;
        _tags
          ..clear()
          ..addAll(recitation.errorTags);
      });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final range = _range;
    final tagNames = {'hifz': l10n.tagHifz, 'tajweed': l10n.tagTajweed, 'tashkeel': l10n.tagTashkeel, 'hesitation': l10n.tagHesitation};

    String pages(Range r) {
      final first = widget.mushaf.pageOf(r.from);
      final end = widget.mushaf.indexOf(r.to);
      if (first == null || end == null) return '';
      final last = widget.mushaf.ayahs[end].lastPage;
      return first == last ? l10n.pageNumber(first) : l10n.pageSpan(first, last);
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(widget.student.name, style: text.titleLarge)),
              TextButton.icon(onPressed: widget.onPlan, icon: const Icon(Icons.tune), label: Text(l10n.planButton)),
            ],
          ),
          if (_correcting != null)
            Text(l10n.correctionTitle, style: const TextStyle(color: AppColors.warning))
          else
            for (final r in widget.student.today)
              Card(
                child: ListTile(
                  dense: true,
                  title: Text('${l10n.todayRecitations}: ${typeName(l10n, r.type)}'),
                  subtitle: Text(l10n.recitedRange(widget.mushaf.describe(r.range), r.grade)),
                  trailing: TextButton(
                    key: r == widget.student.today.last ? const Key('edit-today') : null,
                    onPressed: () => _correct(r),
                    child: Text(l10n.editButton),
                  ),
                ),
              ),
          const SizedBox(height: 8),
          if (_correcting == null)
            Row(
              children: [
                for (final type in recitationTypes)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: ChoiceChip(
                        labelPadding: EdgeInsets.zero,
                        label: SizedBox(
                          width: double.infinity,
                          child: FittedBox(fit: BoxFit.scaleDown, child: Text(typeName(l10n, type))),
                        ),
                        showCheckmark: false,
                        selected: _type == type,
                        onSelected: (_) => setState(() {
                          _type = type;
                          _edited = null;
                        }),
                      ),
                    ),
                  ),
              ],
            ),
          Card(
            child: ListTile(
              title: Text(range == null ? l10n.noSuggestion : widget.mushaf.describe(range)),
              subtitle: range == null ? null : Text(pages(range)),
              trailing: const Icon(Icons.edit_outlined),
              onTap: _editRange,
            ),
          ),
          Text(l10n.errorTagsLabel),
          Wrap(
            spacing: 8,
            children: [
              for (final MapEntry(key: tag, value: name) in tagNames.entries)
                FilterChip(
                  label: Text(name),
                  selected: _tags.contains(tag),
                  onSelected: (on) => setState(() => on ? _tags.add(tag) : _tags.remove(tag)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(l10n.gradeLabel),
          const SizedBox(height: 4),
          Row(
            children: [
              for (var grade = 1; grade <= 5; grade++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: OutlinedButton(
                      key: Key('grade-$grade'),
                      style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                      onPressed: range == null
                          ? null
                          : () => Navigator.pop(
                                context,
                                RecitationInput(
                                  type: _type,
                                  range: range,
                                  grade: grade,
                                  errorTags: _tags.toList(),
                                  corrects: _correcting?.id,
                                ),
                              ),
                      child: Text('$grade', style: text.titleLarge),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
