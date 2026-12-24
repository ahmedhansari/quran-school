import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'module_api.dart';

final staffDayProvider = FutureProvider.autoDispose<({String date, List<Json> items})>((ref) async {
  final data = (await apiGet(ref, '/staff-attendance') as Map).cast<String, Object?>();
  return (date: data['date'] as String, items: rowsOf(data['items']));
}, retry: (_, _) => null);

/// Today's roll of teachers and staff: everyone present until the admin changes it. A change is a new record.
class StaffAttendanceScreen extends ConsumerWidget {
  const StaffAttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final statuses = {
      'present': l10n.attendancePresent,
      'absent': l10n.attendanceAbsent,
      'late': l10n.attendanceLate,
      'excused': l10n.attendanceExcused,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.staffAttendanceTitle)),
      body: Loaded(ref.watch(staffDayProvider), (day) {
        return ListView(children: [
          for (final p in day.items)
            ListTile(
              title: Text(p['name'] as String),
              subtitle: p['recorded_today'] == true ? Text(l10n.staffRecordedToday) : null,
              trailing: Wrap(spacing: 4, children: [
                for (final s in statuses.entries)
                  ChoiceChip(
                    key: Key('status_${p['user_id']}_${s.key}'),
                    label: Text(s.value),
                    selected: p['status'] == s.key,
                    onSelected: (_) => sendChange(
                      context,
                      ref,
                      (api) => api.post('/staff-attendance', data: {
                        'id': newEventId(),
                        'user_id': p['user_id'],
                        'session_date': day.date,
                        'status': s.key,
                        'recorded_at': DateTime.now().toUtc().toIso8601String(),
                      }),
                      reload: [staffDayProvider],
                    ),
                  ),
              ]),
            ),
        ]);
      }),
    );
  }
}
