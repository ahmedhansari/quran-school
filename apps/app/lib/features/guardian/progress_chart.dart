import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'guardian_repository.dart';

const _pagesPerJuz = 20;

String _number(num v) => v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1);

/// Memorised and solid pages, and how both moved over the weeks. Solid comes first: it is what matters.
class ProgressView extends StatelessWidget {
  const ProgressView(this.progress, {super.key});
  final Json progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final total = progress['total_pages'] as num? ?? 0;
    final solid = progress['solid_pages'] as num? ?? 0;
    final weeks = rowsOf(progress['weeks']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.solidPages(_number(solid)), style: text.headlineSmall?.copyWith(color: AppColors.success)),
        Text(l10n.memorizedPages(_number(total)), style: text.titleMedium),
        Text(l10n.juzApprox(_number(total / _pagesPerJuz))),
        Text(l10n.solidExplain, style: text.bodySmall),
        const SizedBox(height: 16),
        if (weeks.isNotEmpty)
          SizedBox(
            key: const Key('progress-chart'),
            height: 180,
            // Time runs right to left, the way the page is read.
            child: CustomPaint(
              painter: _Lines(
                total: [for (final w in weeks) (w['total_pages'] as num).toDouble()],
                solid: [for (final w in weeks) (w['solid_pages'] as num).toDouble()],
                rtl: Directionality.of(context) == TextDirection.rtl,
              ),
            ),
          ),
      ],
    );
  }
}

class _Lines extends CustomPainter {
  _Lines({required this.total, required this.solid, required this.rtl});
  final List<double> total;
  final List<double> solid;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final top = total.fold<double>(1, (m, v) => v > m ? v : m);
    canvas.drawLine(Offset(0, size.height), Offset(size.width, size.height), Paint()..color = AppColors.accent);
    for (final (values, color) in [(total, AppColors.primary), (solid, AppColors.success)]) {
      final points = [
        for (var i = 0; i < values.length; i++)
          () {
            final x = values.length == 1 ? size.width / 2 : size.width * i / (values.length - 1);
            return Offset(rtl ? size.width - x : x, size.height - size.height * 0.95 * values[i] / top);
          }(),
      ];
      final paint = Paint()
        ..color = color
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke;
      final path = Path()..addPolygon(points, false);
      canvas.drawPath(path, paint);
      for (final p in points) {
        canvas.drawCircle(p, 4, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(_Lines old) => old.total != total || old.solid != solid || old.rtl != rtl;
}
