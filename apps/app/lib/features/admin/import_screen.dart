import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/db/database_providers.dart';
import '../../l10n/app_localizations.dart';
import '../dashboard/dashboard_screen.dart' show printPdfProvider;
import '../guardian/guardian_repository.dart' show Json, rowsOf;
import 'admin_repository.dart';
import 'codes_pdf.dart';

const _xlsx = XTypeGroup(
  label: 'Excel',
  extensions: ['xlsx'],
  mimeTypes: ['application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'],
  uniformTypeIdentifiers: ['org.openxmlformats.spreadsheetml.sheet'],
);

/// Lets tests choose a file without the system dialog.
final pickWorkbookProvider = Provider<Future<XFile?> Function()>((ref) => () => openFile(acceptedTypeGroups: const [_xlsx]));

/// Upload, review, then save (US3). Nothing is written before the admin confirms.
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  bool _busy = false;
  String? _message;
  String? _id;
  Json? _preview;
  Json? _result;

  Future<void> _run(Future<void> Function(Dio api, AppLocalizations l10n) work) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await work(ref.read(apiClientProvider), l10n);
    } on DioException catch (e) {
      _message = adminErrorText(l10n, e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _upload() async {
    final file = await ref.read(pickWorkbookProvider)();
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    await _run((api, l10n) async {
      _preview = null;
      _result = null;
      final created = await api.post<Object?>('/imports', data: FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: 'import.xlsx')}));
      _id = (created.data as Map)['id'] as String;
      // The server reads the file in the background; ask until it has an answer.
      for (var attempt = 0; attempt < 30; attempt++) {
        final data = ((await api.get<Object?>('/imports/$_id')).data as Map).cast<String, Object?>();
        if (data['status'] == 'preview') {
          _preview = data;
          return;
        }
        if (data['status'] == 'failed') {
          _message = l10n.importErrorMessage(data['fatal'] as String? ?? 'other');
          return;
        }
        await Future<void>.delayed(const Duration(seconds: 1));
        if (!mounted) return;
      }
      _message = l10n.importStillReading;
    });
  }

  Future<void> _commit() => _run((api, l10n) async {
        final response = await api.post<Object?>('/imports/$_id/commit');
        _result = (response.data as Map).cast<String, Object?>();
        _preview = null;
      });

  Future<void> _template() => _run((api, l10n) async {
        final response = await api.get<List<int>>('/imports/template', options: Options(responseType: ResponseType.bytes));
        final file = XFile.fromData(Uint8List.fromList(response.data!),
            name: 'import-template.xlsx', mimeType: _xlsx.mimeTypes!.first);
        if (kIsWeb) {
          await file.saveTo('import-template.xlsx');
          return;
        }
        final location = await getSaveLocation(suggestedName: 'import-template.xlsx', acceptedTypeGroups: const [_xlsx]);
        if (location != null) await file.saveTo(location.path);
      });

  List<CodeSlip> get _slips => [
        for (final t in rowsOf(_result?['teacher_codes']))
          (name: t['name'] as String, phone: t['phone'] as String, code: t['code'] as String, detail: ''),
        for (final g in rowsOf(_result?['setup_codes']))
          (
            name: g['guardian_name'] as String,
            phone: g['phone'] as String,
            code: g['code'] as String,
            detail: (g['students'] as List).join('، '),
          ),
      ];

  Future<void> _print() async {
    final l10n = AppLocalizations.of(context)!;
    final bytes = await codesPdf(_slips, l10n,
        regular: await rootBundle.load('assets/fonts/Cairo-Regular.ttf'), bold: await rootBundle.load('assets/fonts/Cairo-Bold.ttf'));
    await ref.read(printPdfProvider)(bytes, 'activation-codes.pdf');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Saving a file to a chosen place exists on desktop and web only.
    final canSaveTemplate = ref.watch(isWebProvider) ||
        const {TargetPlatform.windows, TargetPlatform.macOS, TargetPlatform.linux}.contains(defaultTargetPlatform);
    final preview = _preview;
    final result = _result;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.importTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.importIntro),
          const SizedBox(height: 12),
          if (canSaveTemplate) OutlinedButton(onPressed: _busy ? null : _template, child: Text(l10n.downloadTemplate)),
          const SizedBox(height: 8),
          FilledButton(key: const Key('import_pick'), onPressed: _busy ? null : _upload, child: Text(l10n.pickWorkbook)),
          if (_busy) ...[const SizedBox(height: 12), const LinearProgressIndicator(), Text(l10n.importReading)],
          if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!)),
          if (preview != null) ...[
            const SizedBox(height: 16),
            Text(l10n.importSummary(preview['valid_count'] as int, preview['teacher_valid_count'] as int,
                preview['guardian_count'] as int, preview['error_count'] as int)),
            for (final e in rowsOf(preview['errors']))
              ListTile(
                dense: true,
                leading: const Icon(Icons.error_outline),
                title: Text(l10n.importRowError(e['sheet'] as String, e['row'] as int, l10n.importErrorMessage(e['code'] as String))),
              ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('import_commit'),
              onPressed: _busy || (preview['valid_count'] as int) + (preview['teacher_valid_count'] as int) == 0 ? null : _commit,
              child: Text(l10n.importCommit),
            ),
          ],
          if (result != null) ...[
            const SizedBox(height: 16),
            Text(l10n.importSaved, style: Theme.of(context).textTheme.titleMedium),
            if (_slips.isNotEmpty) ...[
              Text(l10n.codeOnce),
              for (final s in _slips)
                ListTile(dense: true, title: Text(s.name), subtitle: SelectableText(s.code, textDirection: TextDirection.ltr)),
              FilledButton.icon(
                key: const Key('import_print_codes'),
                onPressed: _print,
                icon: const Icon(Icons.print_outlined),
                label: Text(l10n.printCodes),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
