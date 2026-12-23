import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../guardian/guardian_repository.dart' show Json, rowsOf;
import 'admin_form.dart';
import 'admin_repository.dart';
import 'import_screen.dart';
import 'schedule_dialog.dart';
import 'school_settings_screen.dart';

/// Students, halaqat and staff of one school (school admin only).
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key, this.schoolId});

  /// Shows the school settings when known.
  final String? schoolId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.adminTitle),
          actions: [
            if (schoolId != null)
              IconButton(
                key: const Key('school_settings'),
                tooltip: l10n.schoolSettings,
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => SchoolSettingsScreen(schoolId: schoolId!))),
              ),
            IconButton(
              tooltip: l10n.importTitle,
              icon: const Icon(Icons.upload_file),
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ImportScreen())),
            ),
          ],
          bottom: TabBar(tabs: [Tab(text: l10n.studentsTab), Tab(text: l10n.halaqatTab), Tab(text: l10n.staffTab)]),
        ),
        body: const TabBarView(children: [_Students(), _Halaqat(), _Staff()]),
      ),
    );
  }
}

/// Sends one change, reloads the lists, and says what happened.
Future<Object?> _send(BuildContext context, WidgetRef ref, Future<Response<Object?>> Function(Dio api) call) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  try {
    final response = await call(ref.read(apiClientProvider));
    container.invalidate(adminStudentsProvider);
    container.invalidate(adminHalaqatProvider);
    container.invalidate(staffProvider);
    messenger.showSnackBar(SnackBar(content: Text(l10n.doneMessage)));
    return response.data;
  } on DioException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(adminErrorText(l10n, e))));
    return null;
  }
}

class _Loaded<T> extends StatelessWidget {
  const _Loaded(this.value, this.builder);
  final AsyncValue<T> value;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) => value.when(
        skipLoadingOnReload: true,
        data: builder,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(adminErrorText(AppLocalizations.of(context)!, e), textAlign: TextAlign.center)),
      );
}

class _AddButton extends StatelessWidget {
  const _AddButton(this.onPressed);
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(8),
        child: FilledButton.icon(
          key: const Key('admin_add'),
          onPressed: onPressed,
          icon: const Icon(Icons.add),
          label: Text(AppLocalizations.of(context)!.addButton),
        ),
      );
}

Widget _menu(String id, Map<String, VoidCallback> actions) => PopupMenuButton<String>(
      key: Key('menu_$id'),
      onSelected: (label) => actions[label]!(),
      itemBuilder: (_) => [for (final label in actions.keys) PopupMenuItem(value: label, child: Text(label))],
    );

class _Students extends ConsumerStatefulWidget {
  const _Students();

  @override
  ConsumerState<_Students> createState() => _StudentsState();
}

class _StudentsState extends ConsumerState<_Students> {
  StudentsKey _key = (q: '', page: 1);

  Future<void> _edit(Json? student) async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showAdminForm(context, student == null ? l10n.addButton : l10n.editAction, [
      FormItem('full_name', l10n.fullNameLabel, initial: student?['full_name'] as String? ?? ''),
      FormItem('gender', l10n.genderLabel,
          initial: student?['gender'] as String? ?? '', choices: {'m': l10n.genderMale, 'f': l10n.genderFemale}),
      if (student != null)
        FormItem('status', l10n.statusLabel, initial: student['status'] as String, choices: {
          'active': l10n.statusActive,
          'graduated': l10n.statusGraduated,
          'transferred': l10n.statusTransferred,
          'left': l10n.statusLeft,
        }),
    ]);
    if (values == null || !mounted) return;
    await _send(context, ref,
        (api) => student == null ? api.post('/students', data: values) : api.patch('/students/${student['id']}', data: values));
  }

  Future<void> _enroll(Json student) async {
    final l10n = AppLocalizations.of(context)!;
    final List<Json> halaqat;
    try {
      halaqat = await ref.read(adminHalaqatProvider.future);
    } on DioException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(adminErrorText(l10n, e))));
      return;
    }
    if (!mounted) return;
    final values = await showAdminForm(context, l10n.enrollAction, [
      FormItem('halaqa', l10n.halaqaLabel, choices: {for (final h in halaqat) h['id'] as String: h['name'] as String}),
    ]);
    if (values == null || !mounted) return;
    await _send(context, ref, (api) => api.post('/halaqat/${values['halaqa']}/enrollments', data: {'student_id': student['id']}));
  }

  Future<void> _unenroll(Json student) async {
    final l10n = AppLocalizations.of(context)!;
    if (!await confirmAction(context, l10n.unenrollAction, l10n.unenrollConfirm) || !mounted) return;
    for (final enrollment in rowsOf(student['enrollments'])) {
      if (!mounted) return;
      await _send(context, ref, (api) => api.post('/enrollments/${enrollment['id']}/end'));
    }
  }

  Future<void> _guardianCode(Json student) async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showAdminForm(
        context, l10n.guardianCodeAction, [FormItem('guardian_phone', l10n.phoneNumberLabel, ltr: true)]);
    if (values == null || !mounted) return;
    final data = await _send(context, ref, (api) => api.post('/link-codes', data: {...values, 'student_ids': [student['id']]}));
    if (data is Map && mounted) await showCode(context, data['code'] as String?);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Kept alive so the enrolment form has the list at hand.
    ref.watch(adminHalaqatProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: TextField(
            decoration: InputDecoration(labelText: l10n.searchStudents, prefixIcon: const Icon(Icons.search)),
            onSubmitted: (q) => setState(() => _key = (q: q.trim(), page: 1)),
          ),
        ),
        _AddButton(() => _edit(null)),
        Expanded(
          child: _Loaded(ref.watch(adminStudentsProvider(_key)), (data) {
            if (data.items.isEmpty) return Center(child: Text(l10n.noItems));
            final pages = (data.total / data.pageSize).ceil();
            return ListView(
              children: [
                for (final s in data.items)
                  ListTile(
                    title: Text(s['full_name'] as String),
                    subtitle: s['status'] == 'active'
                        ? null
                        : Text(switch (s['status']) {
                            'graduated' => l10n.statusGraduated,
                            'transferred' => l10n.statusTransferred,
                            _ => l10n.statusLeft,
                          }),
                    trailing: _menu(s['id'] as String, {
                      l10n.editAction: () => _edit(s),
                      l10n.enrollAction: () => _enroll(s),
                      if (rowsOf(s['enrollments']).isNotEmpty) l10n.unenrollAction: () => _unenroll(s),
                      l10n.guardianCodeAction: () => _guardianCode(s),
                    }),
                  ),
                if (pages > 1)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: _key.page > 1 ? () => setState(() => _key = (q: _key.q, page: _key.page - 1)) : null,
                        child: Text(l10n.prevPage),
                      ),
                      Text('${_key.page} / $pages'),
                      TextButton(
                        onPressed: _key.page < pages ? () => setState(() => _key = (q: _key.q, page: _key.page + 1)) : null,
                        child: Text(l10n.nextPage),
                      ),
                    ],
                  ),
              ],
            );
          }),
        ),
      ],
    );
  }
}

class _Halaqat extends ConsumerWidget {
  const _Halaqat();

  Future<void> _edit(BuildContext context, WidgetRef ref, Json? halaqa) async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showAdminForm(context, halaqa == null ? l10n.addButton : l10n.editAction, [
      FormItem('name', l10n.nameLabel, initial: halaqa?['name'] as String? ?? ''),
      FormItem('level', l10n.levelLabel, initial: halaqa?['level'] as String? ?? '', required: false),
      FormItem('max_students', l10n.maxStudentsLabel, initial: '${halaqa?['max_students'] ?? 20}', number: true),
      if (halaqa != null)
        FormItem('status', l10n.statusLabel,
            initial: halaqa['status'] as String, choices: {'active': l10n.statusActive, 'suspended': l10n.statusSuspended}),
    ]);
    if (values == null || !context.mounted) return;
    final body = <String, Object?>{
      ...values,
      'max_students': int.tryParse(values['max_students']!) ?? 0,
    };
    if (values['level']!.isEmpty) body.remove('level');
    await _send(context, ref, (api) => halaqa == null ? api.post('/halaqat', data: body) : api.patch('/halaqat/${halaqa['id']}', data: body));
  }

  Future<void> _assign(BuildContext context, WidgetRef ref, Json halaqa) async {
    final l10n = AppLocalizations.of(context)!;
    final List<Json> staff;
    try {
      staff = await ref.read(staffProvider.future);
    } on DioException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(adminErrorText(l10n, e))));
      return;
    }
    if (!context.mounted) return;
    final values = await showAdminForm(context, l10n.assignTeacherAction, [
      FormItem('user_id', l10n.teacherLabel, choices: {
        for (final m in staff)
          if (m['role'] == 'teacher') m['user_id'] as String: m['display_name'] as String,
      }),
    ]);
    if (values == null || !context.mounted) return;
    await _send(context, ref, (api) => api.post('/halaqat/${halaqa['id']}/teachers', data: {...values, 'is_primary': true}));
  }

  Future<void> _schedule(BuildContext context, WidgetRef ref, Json halaqa) async {
    final sessions = await showScheduleDialog(context, rowsOf(halaqa['schedule'] ?? const <Object>[]));
    if (sessions == null || !context.mounted) return;
    await _send(context, ref, (api) => api.patch('/halaqat/${halaqa['id']}', data: {'schedule': sessions}));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final staff = ref.watch(staffProvider).value ?? const <Json>[];
    return Column(
      children: [
        _AddButton(() => _edit(context, ref, null)),
        Expanded(
          child: _Loaded(ref.watch(adminHalaqatProvider), (halaqat) {
            if (halaqat.isEmpty) return Center(child: Text(l10n.noItems));
            return ListView(
              children: [
                for (final h in halaqat)
                  ListTile(
                    title: Text(h['name'] as String),
                    subtitle: Text([
                      for (final m in staff)
                        if ((m['halaqa_ids'] as List).contains(h['id'])) m['display_name'] as String,
                      if (h['status'] == 'suspended') l10n.statusSuspended,
                    ].join('، ')),
                    trailing: _menu(h['id'] as String, {
                      l10n.editAction: () => _edit(context, ref, h),
                      l10n.assignTeacherAction: () => _assign(context, ref, h),
                      l10n.scheduleAction: () => _schedule(context, ref, h),
                    }),
                  ),
              ],
            );
          }),
        ),
      ],
    );
  }
}

class _Staff extends ConsumerWidget {
  const _Staff();

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showAdminForm(context, l10n.addButton, [
      FormItem('display_name', l10n.nameLabel),
      FormItem('phone', l10n.phoneNumberLabel, ltr: true),
      FormItem('role', l10n.roleLabel, choices: {'teacher': l10n.roleTeacherOption, 'supervisor': l10n.roleSupervisorOption}),
    ]);
    if (values == null || !context.mounted) return;
    final data = await _send(context, ref, (api) => api.post('/staff', data: values));
    if (data is Map && context.mounted) await showCode(context, data['setup_code'] as String?);
  }

  Future<void> _resetCode(BuildContext context, WidgetRef ref, Json member) async {
    final data = await _send(context, ref, (api) => api.post('/members/${member['user_id']}/setup-code'));
    if (data is Map && context.mounted) await showCode(context, data['code'] as String?);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      children: [
        _AddButton(() => _add(context, ref)),
        Expanded(
          child: _Loaded(ref.watch(staffProvider), (staff) {
            if (staff.isEmpty) return Center(child: Text(l10n.noItems));
            return ListView(
              children: [
                for (final m in staff)
                  ListTile(
                    title: Text(m['display_name'] as String),
                    subtitle: Text(
                        '${m['role'] == 'teacher' ? l10n.roleTeacherOption : l10n.roleSupervisorOption} · \u2066${m['phone']}\u2069'),
                    trailing: _menu(m['user_id'] as String, {
                      l10n.resetCodeAction: () => _resetCode(context, ref, m),
                      l10n.devicesAction: () => showDialog<void>(
                          context: context, builder: (_) => _Devices(userId: m['user_id'] as String)),
                    }),
                  ),
              ],
            );
          }),
        ),
      ],
    );
  }
}

/// The devices one member signed in on; a lost one can be withdrawn (NFR-020).
class _Devices extends ConsumerStatefulWidget {
  const _Devices({required this.userId});
  final String userId;

  @override
  ConsumerState<_Devices> createState() => _DevicesState();
}

class _DevicesState extends ConsumerState<_Devices> {
  late Future<List<Json>> _devices = _load();

  Future<List<Json>> _load() async {
    final response = await ref.read(apiClientProvider).get<Object?>('/members/${widget.userId}/devices');
    return rowsOf((response.data as Map)['items']);
  }

  Future<void> _revoke(String deviceId) async {
    final l10n = AppLocalizations.of(context)!;
    if (!await confirmAction(context, l10n.revokeAction, l10n.revokeConfirm) || !mounted) return;
    await _send(context, ref, (api) => api.post('/members/${widget.userId}/devices/$deviceId/revoke'));
    if (!mounted) return;
    setState(() {
      _devices = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.devicesAction),
      content: SizedBox(
        width: 360,
        child: FutureBuilder(
          future: _devices,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text(adminErrorText(l10n, snapshot.error!));
            final devices = snapshot.data;
            if (devices == null) return const LinearProgressIndicator();
            if (devices.isEmpty) return Text(l10n.noDevices);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final d in devices)
                  ListTile(
                    title: Text(d['device_id'] as String, textDirection: TextDirection.ltr),
                    trailing: d['revoked'] == true
                        ? Text(l10n.revokedLabel)
                        : TextButton(
                            key: Key('revoke_${d['device_id']}'),
                            onPressed: () => _revoke(d['device_id'] as String),
                            child: Text(l10n.revokeAction),
                          ),
                  ),
              ],
            );
          },
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.closeButton))],
    );
  }
}
