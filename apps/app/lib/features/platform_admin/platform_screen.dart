import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../admin/admin_form.dart';
import '../admin/admin_repository.dart' show adminErrorText;
import '../guardian/guardian_repository.dart' show Json, rowsOf;

final platformSchoolsProvider = FutureProvider.autoDispose<List<Json>>(
  (ref) async => rowsOf(((await ref.watch(apiClientProvider).get<Object?>('/platform/schools')).data as Map)['items']),
  retry: (_, _) => null,
);

/// Creates schools and supervising bodies, and switches each school's services (T043).
class PlatformScreen extends ConsumerWidget {
  const PlatformScreen({super.key});

  Future<Object?> _send(BuildContext context, WidgetRef ref, Future<Response<Object?>> Function(Dio api) call) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final response = await call(ref.read(apiClientProvider));
      ref.invalidate(platformSchoolsProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.doneMessage)));
      return response.data;
    } on DioException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(adminErrorText(l10n, e))));
      return null;
    }
  }

  Future<void> _addSchool(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final List<Json> organizations;
    try {
      organizations = rowsOf(((await ref.read(apiClientProvider).get<Object?>('/platform/organizations')).data as Map)['items']);
    } on DioException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(adminErrorText(l10n, e))));
      return;
    }
    if (!context.mounted) return;
    final values = await showAdminForm(context, l10n.addSchool, [
      FormItem('name', l10n.schoolNameLabel),
      FormItem('display_name', l10n.adminNameLabel),
      FormItem('phone', l10n.phoneNumberLabel, ltr: true),
      FormItem('organization_id', l10n.organizationLabel, required: false, choices: {
        '': l10n.noOrganization,
        for (final o in organizations) o['id'] as String: o['name'] as String,
      }),
    ]);
    if (values == null || !context.mounted) return;
    final data = await _send(context, ref, (api) => api.post('/schools', data: {
          'name': values['name'],
          if (values['organization_id']!.isNotEmpty) 'organization_id': values['organization_id'],
          'admin': {'display_name': values['display_name'], 'phone': values['phone']},
        }));
    if (data is Map && context.mounted) await showCode(context, data['admin_setup_code'] as String?);
  }

  Future<void> _addOrganization(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showAdminForm(context, l10n.addOrganization, [FormItem('name', l10n.nameLabel)]);
    if (values == null || !context.mounted) return;
    await _send(context, ref, (api) => api.post('/organizations', data: values));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    // The other modules have no screens yet, so only these two can be switched here.
    final features = {'daily_record_v1': l10n.featureDailyRecord, 'guardian_portal': l10n.featureGuardianPortal};
    return Scaffold(
      appBar: AppBar(title: Text(l10n.platformTitle)),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          FilledButton.icon(
            key: const Key('add_school'),
            onPressed: () => _addSchool(context, ref),
            icon: const Icon(Icons.add),
            label: Text(l10n.addSchool),
          ),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => _addOrganization(context, ref), child: Text(l10n.addOrganization)),
          const SizedBox(height: 8),
          ...ref.watch(platformSchoolsProvider).when(
                skipLoadingOnReload: true,
                loading: () => [const Center(child: CircularProgressIndicator())],
                error: (e, _) => [Text(adminErrorText(l10n, e), textAlign: TextAlign.center)],
                data: (schools) => [
                  for (final s in schools)
                    Card(
                      child: Column(
                        children: [
                          ListTile(title: Text(s['name'] as String)),
                          for (final f in features.entries)
                            SwitchListTile(
                              key: Key('feature_${s['id']}_${f.key}'),
                              title: Text(f.value),
                              value: (s['features'] as Map)[f.key] == true,
                              onChanged: (on) =>
                                  _send(context, ref, (api) => api.put('/schools/${s['id']}/features/${f.key}', data: {'enabled': on})),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
        ],
      ),
    );
  }
}
