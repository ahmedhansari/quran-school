import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quran_school_app/core/date/libyan_hijri_calendar.dart';
import 'package:quran_school_app/l10n/app_localizations.dart';

/// Platform admin screen for managing official Libyan `hijri_month_starts`.
class HijriMonthStartsAdminScreen extends ConsumerStatefulWidget {
  const HijriMonthStartsAdminScreen({super.key});

  @override
  ConsumerState<HijriMonthStartsAdminScreen> createState() =>
      _HijriMonthStartsAdminScreenState();
}

class _HijriMonthStartsAdminScreenState
    extends ConsumerState<HijriMonthStartsAdminScreen> {
  final _yearController = TextEditingController();
  final _monthController = TextEditingController();
  final _gregorianController = TextEditingController();

  @override
  void dispose() {
    _yearController.dispose();
    _monthController.dispose();
    _gregorianController.dispose();
    super.dispose();
  }

  void _save() {
    final year = int.tryParse(_yearController.text.trim());
    final month = int.tryParse(_monthController.text.trim());
    final gregorian = DateTime.tryParse(_gregorianController.text.trim());

    if (year == null || month == null || month < 1 || month > 12 || gregorian == null) {
      return;
    }

    ref.read(hijriMonthStartsProvider.notifier).upsert(
      HijriMonthStart(
        year: year,
        month: month,
        gregorianStart: gregorian,
      ),
    );
    _yearController.clear();
    _monthController.clear();
    _gregorianController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final entries = ref.watch(hijriMonthStartsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.hijriMonthStartsAdminTitle),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('hijri_year_field'),
              controller: _yearController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.hijriYearLabel),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('hijri_month_field'),
              controller: _monthController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.hijriMonthLabel),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('gregorian_start_field'),
              controller: _gregorianController,
              decoration: InputDecoration(
                labelText: l10n.gregorianStartDateLabel,
                hintText: 'YYYY-MM-DD',
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              key: const Key('save_month_start_button'),
              onPressed: _save,
              child: Text(l10n.saveButton),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final gregorianIso =
                      '${entry.gregorianStart.year.toString().padLeft(4, '0')}-'
                      '${entry.gregorianStart.month.toString().padLeft(2, '0')}-'
                      '${entry.gregorianStart.day.toString().padLeft(2, '0')}';
                  final hijriCode =
                      '${entry.year}/${entry.month.toString().padLeft(2, '0')}';
                  return ListTile(
                    title: Text(hijriCode),
                    subtitle: Text(gregorianIso),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
