import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../l10n/app_localizations.dart';
import 'guardian_repository.dart';
import 'remote_view.dart';

/// The inbox, and how often the summary comes.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _send(BuildContext context, Future<Object?> Function() request) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await request();
    } on DioException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final api = ref.watch(apiClientProvider);
    final frequency = ref.watch(frequencyProvider).value;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.notificationsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text(l10n.frequencyTitle),
          const SizedBox(height: 4),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'daily', label: Text(l10n.frequencyDaily)),
              ButtonSegment(value: 'weekly', label: Text(l10n.frequencyWeekly)),
              ButtonSegment(value: 'off', label: Text(l10n.frequencyOff)),
            ],
            emptySelectionAllowed: true,
            selected: {?frequency},
            onSelectionChanged: (s) => _send(context, () async {
              if (s.isEmpty) return null;
              await api.put<Object?>('/guardian/notification-prefs', data: {'frequency': s.first});
              ref.invalidate(frequencyProvider);
              return null;
            }),
          ),
          const SizedBox(height: 12),
          RemoteView(
            value: ref.watch(notificationsProvider),
            onRetry: () => ref.invalidate(notificationsProvider),
            builder: (items) => Column(
              children: [
                if (items.isEmpty) Text(l10n.noNotifications),
                for (final item in items) _tile(context, ref, api, item),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, WidgetRef ref, Dio api, Json item) {
    final l10n = AppLocalizations.of(context)!;
    final data = (item['data'] as Map).cast<String, Object?>();
    final name = data['student_name'] as String? ?? '';
    final date = MaterialLocalizations.of(context).formatMediumDate(DateTime.parse(data['date'] as String));
    final unread = item['read_at'] == null;
    final message = item['kind'] == 'absence'
        ? l10n.absenceNotice(name, date)
        : l10n.summaryNotice(name, data['present'] as int? ?? 0, data['absent'] as int? ?? 0, data['recitations'] as int? ?? 0);
    return Card(
      child: ListTile(
        leading: Icon(unread ? Icons.notifications_active : Icons.notifications_none),
        title: Text(message, style: unread ? const TextStyle(fontWeight: FontWeight.bold) : null),
        subtitle: Text(date),
        onTap: unread
            ? () => _send(context, () async {
                  await api.post<Object?>('/guardian/notifications/${item['id']}/read');
                  ref.invalidate(notificationsProvider);
                  return null;
                })
            : null,
      ),
    );
  }
}
