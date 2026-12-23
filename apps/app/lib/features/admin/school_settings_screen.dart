import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../guardian/guardian_repository.dart' show Json;
import 'admin_repository.dart' show adminErrorText;

/// Name, study days and the day of the weekly summary (T043).
class SchoolSettingsScreen extends ConsumerStatefulWidget {
  const SchoolSettingsScreen({super.key, required this.schoolId});
  final String schoolId;

  @override
  ConsumerState<SchoolSettingsScreen> createState() => _SchoolSettingsScreenState();
}

class _SchoolSettingsScreenState extends ConsumerState<SchoolSettingsScreen> {
  /// Saturday first. The server counts from 0 = Sunday.
  static const _week = [6, 0, 1, 2, 3, 4, 5];

  final _name = TextEditingController();
  final Set<int> _days = {};
  int _summaryDay = 6;
  bool _loaded = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = ((await ref.read(apiClientProvider).get<Object?>('/schools/${widget.schoolId}')).data as Map).cast<String, Object?>();
      if (mounted) _fill(data);
    } on DioException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _fill(Json data) => setState(() {
        _name.text = data['name'] as String;
        _days
          ..clear()
          ..addAll((data['study_days'] as List).cast<int>());
        _summaryDay = data['weekly_summary_day'] as int;
        _loaded = true;
      });

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    if (_name.text.trim().length < 2 || _days.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.requiredField)));
      return;
    }
    try {
      await ref.read(apiClientProvider).patch<Object?>('/schools/${widget.schoolId}',
          data: {'name': _name.text.trim(), 'study_days': _days.toList()..sort(), 'weekly_summary_day': _summaryDay});
      messenger.showSnackBar(SnackBar(content: Text(l10n.doneMessage)));
    } on DioException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(adminErrorText(l10n, e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // The weekday names are keyed 1 = Monday, so Sunday (0 here) is 7.
    String day(int d) => l10n.weekday('d${d == 0 ? 7 : d}');

    return Scaffold(
      appBar: AppBar(title: Text(l10n.schoolSettings)),
      body: !_loaded
          ? Center(child: _error == null ? const CircularProgressIndicator() : Text(adminErrorText(l10n, _error!)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(key: const Key('school_name'), controller: _name, decoration: InputDecoration(labelText: l10n.schoolNameLabel)),
                const SizedBox(height: 16),
                Text(l10n.studyDaysLabel),
                for (final d in _week)
                  CheckboxListTile(
                    key: Key('study_day_$d'),
                    title: Text(day(d)),
                    value: _days.contains(d),
                    onChanged: (on) => setState(() => on == true ? _days.add(d) : _days.remove(d)),
                  ),
                DropdownButtonFormField<int>(
                  initialValue: _summaryDay,
                  decoration: InputDecoration(labelText: l10n.weeklySummaryDayLabel),
                  items: [for (final d in _week) DropdownMenuItem(value: d, child: Text(day(d)))],
                  onChanged: (d) => _summaryDay = d ?? _summaryDay,
                ),
                const SizedBox(height: 16),
                FilledButton(key: const Key('save_settings'), onPressed: _save, child: Text(l10n.saveButton)),
              ],
            ),
    );
  }
}
