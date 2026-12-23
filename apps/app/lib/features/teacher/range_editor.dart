import 'package:material_ui/material_ui.dart';

import '../../core/progress/next_range.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'halaqa_repository.dart';

Widget surahField(BuildContext context, MushafData mushaf, {required Key key, required int value, required ValueChanged<int> onChanged}) =>
    DropdownButtonFormField<int>(
      key: key,
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: AppLocalizations.of(context)!.surahLabel),
      items: [for (var s = 1; s < mushaf.names.length; s++) DropdownMenuItem(value: s, child: Text('$s. ${mushaf.names[s]}'))],
      onChanged: (v) => onChanged(v!),
    );

/// Asks for a range; returns `null` when cancelled.
class RangeEditor extends StatefulWidget {
  const RangeEditor({super.key, required this.mushaf, this.initial});
  final MushafData mushaf;
  final Range? initial;

  @override
  State<RangeEditor> createState() => _RangeEditorState();
}

class _RangeEditorState extends State<RangeEditor> {
  late int _fromSurah = widget.initial?.from.$1 ?? 1;
  late int _toSurah = widget.initial?.to.$1 ?? 1;
  late final _fromAyah = TextEditingController(text: '${widget.initial?.from.$2 ?? 1}');
  late final _toAyah = TextEditingController(text: '${widget.initial?.to.$2 ?? 1}');
  bool _invalid = false;

  @override
  void dispose() {
    _fromAyah.dispose();
    _toAyah.dispose();
    super.dispose();
  }

  void _confirm() {
    final from = int.tryParse(_fromAyah.text);
    final to = int.tryParse(_toAyah.text);
    final range = from == null || to == null ? null : (from: (_fromSurah, from), to: (_toSurah, to));
    if (range == null || !widget.mushaf.isValidRange(range)) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context, range);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    Widget end(String label, String key, int surah, ValueChanged<int> onSurah, TextEditingController ayah) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(flex: 3, child: surahField(context, widget.mushaf, key: Key('$key-surah'), value: surah, onChanged: onSurah)),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextField(
                    key: Key('$key-ayah'),
                    controller: ayah,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: l10n.ayahLabel),
                  ),
                ),
              ],
            ),
          ],
        );

    return AlertDialog(
      title: Text(l10n.editRange),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              end(l10n.fromLabel, 'from', _fromSurah, (s) => setState(() {
                    _fromSurah = s;
                    if (_toSurah < s) _toSurah = s;
                  }), _fromAyah),
              const SizedBox(height: 12),
              KeyedSubtree(
                key: ValueKey(_toSurah),
                child: end(l10n.toLabel, 'to', _toSurah, (s) => setState(() => _toSurah = s), _toAyah),
              ),
              if (_invalid) Text(l10n.invalidRange, style: const TextStyle(color: AppColors.error)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancelButton)),
        TextButton(onPressed: _confirm, child: Text(l10n.confirmButton)),
      ],
    );
  }
}
