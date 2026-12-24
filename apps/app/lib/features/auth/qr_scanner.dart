import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../l10n/app_localizations.dart';

/// Opens the camera and returns what the first QR code says, or null when the user backs out.
typedef QrScanner = Future<String?> Function(BuildContext context);

/// Only phones have a camera worth scanning with: `null` on web and desktop, where the code is typed.
final qrScannerProvider = Provider<QrScanner?>((ref) {
  if (kIsWeb) return null;
  return switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => scanQrCode,
    _ => null,
  };
});

Future<String?> scanQrCode(BuildContext context) =>
    Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const QrScanScreen()));

class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  bool _done = false;

  void _found(BarcodeCapture capture) {
    final value = capture.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
    if (_done || value == null || value.trim().isEmpty) return;
    _done = true;
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.scanQrTitle)),
      body: MobileScanner(
        onDetect: _found,
        errorBuilder: (context, error) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(l10n.scanQrCameraError, textAlign: TextAlign.center))),
      ),
    );
  }
}
