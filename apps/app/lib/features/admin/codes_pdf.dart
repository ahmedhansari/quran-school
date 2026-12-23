import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../l10n/app_localizations.dart';

typedef CodeSlip = ({String name, String phone, String code, String detail});

/// One slip per person, to cut and hand over: name, phone, code and the same code as a QR (FR-013).
Future<Uint8List> codesPdf(List<CodeSlip> slips, AppLocalizations l10n, {required ByteData regular, required ByteData bold}) {
  final document = pw.Document(theme: pw.ThemeData.withFont(base: pw.Font.ttf(regular), bold: pw.Font.ttf(bold)));
  document.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    textDirection: pw.TextDirection.rtl,
    build: (context) => [
      pw.Text(l10n.codesPdfTitle, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
      pw.Text(l10n.codesPdfHint),
      pw.SizedBox(height: 12),
      for (final slip in slips)
        pw.Container(
          padding: const pw.EdgeInsets.all(8),
          margin: const pw.EdgeInsets.only(bottom: 8),
          decoration: pw.BoxDecoration(border: pw.Border.all(style: pw.BorderStyle.dashed)),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(slip.name, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  if (slip.detail.isNotEmpty) pw.Text(slip.detail),
                  pw.Text(slip.phone, textDirection: pw.TextDirection.ltr),
                  pw.Text(slip.code, textDirection: pw.TextDirection.ltr, style: const pw.TextStyle(fontSize: 16)),
                ],
              ),
              pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: slip.code, drawText: false, width: 64, height: 64),
            ],
          ),
        ),
    ],
  ));
  return document.save();
}
