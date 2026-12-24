
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../l10n/app_localizations.dart';
import 'module_api.dart';

String _day(DateTime d) => d.toIso8601String().substring(0, 10);
String _num(Object? v) => v is num ? (v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1)) : '-';
String _pct(Object? v) => v is num ? '${(v * 100).round()}%' : '-';

/// The last 30 days of one halaqa, from the same figures as the dashboard.
final halaqaReportProvider = FutureProvider.autoDispose.family<Json, String>((ref, id) async {
  final today = DateTime.now();
  final data = await apiGet(ref, '/reports/halaqa/$id', {'from': _day(today.subtract(const Duration(days: 29))), 'to': _day(today)});
  return (data as Map).cast<String, Object?>();
}, retry: (_, _) => null);

/// The printable halaqa report, with the Arabic fonts embedded.
Future<Uint8List> halaqaReportPdf(Json data, AppLocalizations l10n, {required ByteData regular, required ByteData bold}) {
  final theme = pw.ThemeData.withFont(base: pw.Font.ttf(regular), bold: pw.Font.ttf(bold));
  final document = pw.Document(theme: theme);
  document.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    textDirection: pw.TextDirection.rtl,
    build: (context) => [
      pw.Text(data['halaqa_name'] as String, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
      pw.Text(l10n.reportPeriod(data['from'] as String, data['to'] as String)),
      pw.SizedBox(height: 12),
      pw.Text('${l10n.reportsSolid}: ${_num(data['solid_pages'])}'),
      pw.SizedBox(height: 12),
      if (rowsOf(data['struggling']).isNotEmpty) ...[
        pw.Text(l10n.reportsStruggling, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        for (final s in rowsOf(data['struggling'])) pw.Text(s['name'] as String),
        pw.SizedBox(height: 12),
      ],
      pw.Text(l10n.reportsStudents, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      pw.TableHelper.fromTextArray(
        cellAlignment: pw.Alignment.centerRight,
        headerAlignment: pw.Alignment.centerRight,
        headers: [l10n.reportsSolid, l10n.reportsStudents],
        data: [for (final s in rowsOf(data['students'])) [_num(s['solid_pages']), s['name'] as String]],
      ),
    ],
  ));
  return document.save();
}

class HalaqaReportScreen extends ConsumerWidget {
  const HalaqaReportScreen({super.key, required this.halaqaId, required this.halaqaName});
  final String halaqaId;
  final String halaqaName;

  Future<void> _print(AppLocalizations l10n, Json data) async {
    final bytes = await halaqaReportPdf(data, l10n,
        regular: await rootBundle.load('assets/fonts/Cairo-Regular.ttf'), bold: await rootBundle.load('assets/fonts/Cairo-Bold.ttf'));
    await Printing.sharePdf(bytes: bytes, filename: 'halaqa-report.pdf');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final value = ref.watch(halaqaReportProvider(halaqaId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.reportsTitle), actions: [
        IconButton(key: const Key('report_print'), tooltip: l10n.reportsPrint, onPressed: value.hasValue ? () => _print(l10n, value.value!) : null, icon: const Icon(Icons.print_outlined)),
      ]),
      body: Loaded<Json>(value, (d) => ListView(padding: const EdgeInsets.all(12), children: [
            Text(d['halaqa_name'] as String, style: Theme.of(context).textTheme.titleLarge),
            Text(l10n.reportPeriod(d['from'] as String, d['to'] as String)),
            const SizedBox(height: 8),
            Text('${l10n.reportsSolid}: ${_num(d['solid_pages'])}'),
            Text(l10n.halaqaLine(_pct(d['attendance_rate']), _num(d['new_pages']), _num(d['solid_pages']))),
            if (rowsOf(d['struggling']).isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(l10n.reportsStruggling, style: Theme.of(context).textTheme.titleMedium),
              for (final s in rowsOf(d['struggling'])) ListTile(title: Text(s['name'] as String)),
            ],
            const SizedBox(height: 12),
            Text(l10n.reportsStudents, style: Theme.of(context).textTheme.titleMedium),
            for (final s in rowsOf(d['students'])) ListTile(title: Text(s['name'] as String), trailing: Text(_num(s['solid_pages']))),
          ])),
    );
  }
}
