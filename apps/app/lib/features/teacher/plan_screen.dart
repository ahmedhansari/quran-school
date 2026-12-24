import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/db/app_database.dart';
import '../../core/db/database_providers.dart';
import '../../core/progress/next_range.dart';
import '../../l10n/app_localizations.dart';
import '../../core/auth/session_controller.dart';
import '../modules/notes_screen.dart';
import 'halaqa_repository.dart';
import 'range_editor.dart';

const _thumnsPerHizb = 8;
const _maxHizbs = 60;

/// A student's memorisation plan. Saving needs a connection: the server owns it.
class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key, required this.student, required this.mushaf});
  final StudentToday student;
  final MushafData mushaf;

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  final _form = GlobalKey<FormState>();
  late final Plan? _plan = widget.student.plan;
  late bool _backward = _plan?.direction == 'backward';
  late int _surah = _plan?.startSurah ?? 1;
  late String _unit = _plan?.dailyNewAyahs != null
      ? 'ayahs'
      : _plan?.dailyNewThumns != null
          ? 'thumns'
          : _plan?.dailyNewLines != null
              ? 'lines'
              : 'ayahs';
  late final _ayah = TextEditingController(text: '${_plan?.startAyah ?? 1}');
  late final _amount = TextEditingController(
      text: '${(_plan?.dailyNewAyahs ?? _plan?.dailyNewThumns ?? _plan?.dailyNewLines ?? 5).toInt()}');
  late final _minor = TextEditingController(text: '${_plan?.minorReviewPages?.toInt() ?? 0}');
  late final _major = TextEditingController(text: _trim(_majorHizbs(_plan)));
  bool _busy = false;

  String? get _schoolId => switch (ref.watch(sessionProvider)) { Ready(:final membership) => membership?.schoolId, _ => null };

  /// The teacher chooses the major review in hizbs, half a hizb at least. A plan
  /// still measured in juz (two hizbs each) is rounded up to the next half.
  static double _majorHizbs(Plan? plan) {
    final thumns = plan?.majorReviewThumns;
    final hizbs = thumns != null ? thumns / _thumnsPerHizb : (plan?.majorReviewJuz ?? 0) * 2;
    return (hizbs * 2).ceil() / 2;
  }

  static String _trim(double v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  @override
  void dispose() {
    for (final c in [_ayah, _amount, _minor, _major]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    final amount = int.parse(_amount.text);
    final hizbs = double.parse(_major.text);
    final majorThumns = hizbs == 0 ? null : (hizbs * _thumnsPerHizb).round();
    final body = {
      'direction': _backward ? 'backward' : 'forward',
      'start_surah': _surah,
      'start_ayah': int.parse(_ayah.text),
      'daily_new_ayahs': _unit == 'ayahs' ? amount : null,
      'daily_new_lines': _unit == 'lines' ? amount : null,
      'daily_new_thumns': _unit == 'thumns' ? amount : null,
      'minor_review_pages': int.parse(_minor.text),
      'major_review_juz': 0,
      'major_review_thumns': majorThumns,
    };
    try {
      await ref.read(apiClientProvider).put<void>('/students/${widget.student.id}/plan', data: body);
      final db = (await ref.read(localDatabaseProvider.future))!;
      await db.into(db.plans).insertOnConflictUpdate(PlansCompanion.insert(
            studentId: widget.student.id,
            direction: body['direction'] as String,
            startSurah: _surah,
            startAyah: body['start_ayah'] as int,
            dailyNewAyahs: Value(_unit == 'ayahs' ? amount.toDouble() : null),
            dailyNewLines: Value(_unit == 'lines' ? amount.toDouble() : null),
            dailyNewThumns: Value(_unit == 'thumns' ? amount.toDouble() : null),
            minorReviewPages: Value(double.parse(_minor.text)),
            majorReviewJuz: const Value(0),
            majorReviewThumns: Value(majorThumns?.toDouble()),
          ));
      messenger.showSnackBar(SnackBar(content: Text(l10n.planSaved)));
      navigator.pop();
    } on DioException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.response == null ? l10n.planOffline : l10n.planFailed)));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    Widget number(String key, TextEditingController controller, String label, int min, int max) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
            key: Key(key),
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: label),
            validator: (v) {
              final n = int.tryParse(v ?? '');
              return n == null || n < min || n > max ? l10n.invalidValue : null;
            },
          ),
        );

    final maxAmount = switch (_unit) { 'thumns' => 16, 'lines' => 150, _ => 286 };

    return Scaffold(
      appBar: AppBar(title: Text('${l10n.planTitle}: ${widget.student.name}'), actions: [
        NotesAction(schoolId: _schoolId, studentId: widget.student.id, name: widget.student.name),
      ]),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.planDirection),
            const SizedBox(height: 4),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(l10n.planForward)),
                ButtonSegment(value: true, label: Text(l10n.planBackward)),
              ],
              selected: {_backward},
              onSelectionChanged: (s) => setState(() => _backward = s.first),
            ),
            const SizedBox(height: 12),
            Text(l10n.planStart),
            const SizedBox(height: 4),
            surahField(context, widget.mushaf, key: const Key('plan-surah'), value: _surah, onChanged: (s) => setState(() => _surah = s)),
            const SizedBox(height: 12),
            number('plan-ayah', _ayah, l10n.ayahLabel, 1, _surah < widget.mushaf.counts.length ? widget.mushaf.counts[_surah] : 1),
            Text(l10n.planDailyNew),
            const SizedBox(height: 4),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'ayahs', label: Text(l10n.planUnitAyahs)),
                ButtonSegment(value: 'lines', label: Text(l10n.planUnitLines)),
                ButtonSegment(value: 'thumns', label: Text(l10n.planUnitThumns)),
              ],
              selected: {_unit},
              onSelectionChanged: (s) => setState(() => _unit = s.first),
            ),
            const SizedBox(height: 8),
            number('plan-amount', _amount, l10n.planDailyNew, 1, maxAmount),
            number('plan-minor', _minor, l10n.planMinor, 0, 604),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextFormField(
                key: const Key('plan-major'),
                controller: _major,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.planMajor),
                validator: (v) {
                  final n = double.tryParse(v ?? '');
                  final valid = n != null && n >= 0 && n <= _maxHizbs && n * 2 == (n * 2).roundToDouble();
                  return valid ? null : l10n.planMajorInvalid;
                },
              ),
            ),
            FilledButton(onPressed: _busy ? null : _save, child: Text(l10n.saveButton)),
          ],
        ),
      ),
    );
  }
}
