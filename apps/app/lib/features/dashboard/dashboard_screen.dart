import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../guardian/guardian_repository.dart' show Json, rowsOf;
import '../guardian/remote_view.dart';
import 'dashboard_repository.dart';
import '../../core/flags/feature_flags.dart';
import '../modules/reports_screen.dart';
import 'student_report.dart';

/// Hands a finished PDF to the system's print and share sheet.
final printPdfProvider = Provider<Future<void> Function(Uint8List bytes, String name)>(
  (ref) => (bytes, name) async {
    await Printing.sharePdf(bytes: bytes, filename: name);
  },
);

String _percent(Object? v) => v == null ? '—' : '${((v as num) * 100).round()}%';
String _number(Object? v) {
  final n = v as num? ?? 0;
  return n == n.roundToDouble() ? '${n.toInt()}' : n.toStringAsFixed(1);
}

/// The five indicators of the school, or of one halaqa (US5).
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key, required this.schoolId, this.halaqaId, this.halaqaName});
  final String schoolId;
  final String? halaqaId;
  final String? halaqaName;

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _range = '7d';

  Future<void> _report(String studentId) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final res = await ref.read(apiClientProvider).get<Object?>('/students/$studentId/report');
      final bytes = await studentReportPdf(
        (res.data as Map).cast(),
        l10n,
        regular: await rootBundle.load('assets/fonts/Cairo-Regular.ttf'),
        bold: await rootBundle.load('assets/fonts/Cairo-Bold.ttf'),
      );
      await ref.read(printPdfProvider)(bytes, 'student-report.pdf');
    } on DioException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.response == null ? l10n.authOffline : l10n.loadFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final key = (schoolId: widget.schoolId, range: _range, halaqaId: widget.halaqaId);
    return Scaffold(
      appBar: AppBar(title: Text(widget.halaqaName ?? l10n.dashboardTitle), actions: [
        if (widget.halaqaId != null && (ref.watch(enabledFeaturesProvider(widget.schoolId)).value?.contains('reports') ?? false))
          IconButton(
            key: const Key('open_halaqa_report'),
            tooltip: l10n.reportsTitle,
            icon: const Icon(Icons.description_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => HalaqaReportScreen(halaqaId: widget.halaqaId!, halaqaName: widget.halaqaName ?? ''))),
          ),
      ]),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Center(
            child: SegmentedButton<String>(
              segments: [
                ButtonSegment(value: '7d', label: Text(l10n.range7)),
                ButtonSegment(value: '30d', label: Text(l10n.range30)),
              ],
              selected: {_range},
              onSelectionChanged: (s) => setState(() => _range = s.first),
            ),
          ),
          const SizedBox(height: 12),
          RemoteView(
            value: ref.watch(dashboardProvider(key)),
            onRetry: () => ref.invalidate(dashboardProvider(key)),
            builder: (dashboard) => _content(context, dashboard),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, Dashboard dashboard) {
    final l10n = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final data = dashboard.data;
    final struggling = rowsOf(data['struggling']);
    final updated = DateTime.tryParse(data['generated_at'] as String? ?? '')?.toLocal();
    final curve = rowsOf(data['curve']);

    Widget card(String label, String value) => Card(
          child: ListTile(title: Text(label), trailing: Text(value, style: text.headlineSmall)),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (dashboard.cached && updated != null)
          Card(
            color: AppColors.accent.withValues(alpha: 0.2),
            child: ListTile(
              leading: const Icon(Icons.cloud_off),
              title: Text(l10n.cachedNumbers(
                  '${MaterialLocalizations.of(context).formatMediumDate(updated)} ${TimeOfDay.fromDateTime(updated).format(context)}')),
            ),
          ),
        card(l10n.solidTotal, _number(data['solid_pages'])),
        card(l10n.newPagesTotal, _number(data['new_pages'])),
        card(l10n.attendanceRate, _percent(data['attendance_rate'])),
        card(l10n.reviewSuccess, _percent(data['review_success_rate'])),
        card(l10n.strugglingCount, '${struggling.length}'),
        if (curve.length > 1) ...[
          const SizedBox(height: 8),
          Text(l10n.attendanceCurve, style: text.titleMedium),
          SizedBox(
            key: const Key('dashboard-curve'),
            height: 80,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final day in curve)
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      height: 80 * ((day['attendance_rate'] as num?) ?? 0).toDouble(),
                      color: AppColors.primary,
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (struggling.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(l10n.strugglingTitle, style: text.titleMedium),
          for (final s in struggling) _student(context, s),
        ],
        if (widget.halaqaId == null) ...[
          const SizedBox(height: 12),
          Text(l10n.halaqatTitle, style: text.titleMedium),
          for (final h in rowsOf(data['halaqat']))
            Card(
              child: ListTile(
                title: Text(h['name'] as String? ?? ''),
                subtitle: Text(l10n.halaqaLine(_percent(h['attendance_rate']), _number(h['new_pages']), _number(h['solid_pages']))),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => DashboardScreen(schoolId: widget.schoolId, halaqaId: h['id'] as String, halaqaName: h['name'] as String?),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _student(BuildContext context, Json student) {
    final l10n = AppLocalizations.of(context)!;
    final reasons = {'low_grades': l10n.reasonLowGrades, 'absence': l10n.reasonAbsence};
    return Card(
      child: ListTile(
        title: Text(student['name'] as String),
        subtitle: Text([
          student['halaqa_name'] as String? ?? '',
          for (final r in (student['reasons'] as List)) reasons[r] ?? '',
        ].join(' · ')),
        trailing: IconButton(
          key: Key('report-${student['student_id']}'),
          tooltip: l10n.studentReport,
          icon: const Icon(Icons.picture_as_pdf_outlined),
          onPressed: () => _report(student['student_id'] as String),
        ),
      ),
    );
  }
}
