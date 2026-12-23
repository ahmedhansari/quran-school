import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../l10n/app_localizations.dart';
import '../guardian/guardian_repository.dart' show Json, rowsOf;

String _number(num v) => v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1);

/// The printable Arabic report of one student (FR-071), with the fonts embedded.
Future<Uint8List> studentReportPdf(Json data, AppLocalizations l10n, {required ByteData regular, required ByteData bold}) {
  final theme = pw.ThemeData.withFont(base: pw.Font.ttf(regular), bold: pw.Font.ttf(bold));
  final attendance = (data['attendance'] as Map).cast<String, Object?>();
  final types = {'new': l10n.typeNew, 'minor_review': l10n.typeMinor, 'major_review': l10n.typeMajor};

  String range(Json r) => r['from_surah_name'] == r['to_surah_name']
      ? '${r['from_surah_name']} ${r['from_ayah']} - ${r['to_ayah']}'
      : '${r['from_surah_name']} ${r['from_ayah']} - ${r['to_surah_name']} ${r['to_ayah']}';

  final document = pw.Document(theme: theme);
  document.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    textDirection: pw.TextDirection.rtl,
    build: (context) => [
      pw.Text(data['school_name'] as String, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
      pw.Text(l10n.reportTitle(data['student_name'] as String), style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
      if (data['halaqa_name'] != null) pw.Text(data['halaqa_name'] as String),
      pw.Text(l10n.reportPeriod(data['from'] as String, data['to'] as String)),
      pw.SizedBox(height: 12),
      pw.Text(l10n.solidPages(_number(data['solid_pages'] as num))),
      pw.Text(l10n.memorizedPages(_number(data['total_pages'] as num))),
      pw.Text(l10n.attendanceSummary(
          attendance['present'] as int, attendance['absent'] as int, attendance['late'] as int, attendance['excused'] as int)),
      pw.SizedBox(height: 12),
      if (rowsOf(data['recitations']).isEmpty)
        pw.Text(l10n.noRecords)
      else
        pw.TableHelper.fromTextArray(
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          cellAlignment: pw.Alignment.centerRight,
          headerAlignment: pw.Alignment.centerRight,
          // Columns are laid out left to right, so they are listed from the last to the first.
          headers: [l10n.reportGrade, l10n.reportRange, l10n.reportType, l10n.reportDate],
          data: [
            for (final r in rowsOf(data['recitations']))
              ['${r['grade']}', range(r), types[r['type']] ?? '', r['date'] as String],
          ],
        ),
    ],
  ));
  return document.save();
}
