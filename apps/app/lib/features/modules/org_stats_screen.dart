import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'module_api.dart';

String _day(DateTime d) => d.toIso8601String().substring(0, 10);
String _num(Object? v) => v is num ? (v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1)) : '-';
String _pct(Object? v) => v is num ? '${(v * 100).round()}%' : '-';

final orgStatsProvider = FutureProvider.autoDispose.family<Json, String>((ref, id) async {
  final today = DateTime.now();
  final data = await apiGet(ref, '/organizations/$id/stats', {'from': _day(today.subtract(const Duration(days: 29))), 'to': _day(today)});
  return (data as Map).cast<String, Object?>();
}, retry: (_, _) => null);

/// Figures per school of an organisation. A school too small to show is named, but its numbers are not (FR-094).
class OrgStatsScreen extends ConsumerWidget {
  const OrgStatsScreen({super.key, required this.organizationId});
  final String organizationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.orgStatsTitle)),
      body: Loaded<Json>(ref.watch(orgStatsProvider(organizationId)), (d) {
        final total = (d['total'] as Map).cast<String, Object?>();
        return ListView(padding: const EdgeInsets.all(12), children: [
          for (final s in rowsOf(d['schools']))
            Card(
              child: ListTile(
                title: Text(s['name'] as String),
                subtitle: s['suppressed'] == true
                    ? Text(l10n.orgStatsSuppressed)
                    : Text('${l10n.halaqaLine(_pct(s['attendance_rate']), _num(s['new_pages']), _num(s['solid_pages']))} · ${s['students']}'),
              ),
            ),
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: ListTile(title: Text(l10n.orgStatsTotal), subtitle: Text('${total['students']} · ${l10n.reportsSolid}: ${_num(total['solid_pages'])}')),
          ),
        ]);
      }),
    );
  }
}
