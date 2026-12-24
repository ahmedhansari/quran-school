import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../admin/admin_form.dart';
import '../admin/admin_repository.dart' show adminErrorText, staffProvider;
import 'exam_outbox.dart';
import 'module_api.dart';

final examsReadyProvider = FutureProvider.autoDispose<List<Json>>((ref) async => rowsOf((await apiGet(ref, '/exams/ready') as Map)['items']), retry: (_, _) => null);
final examsGapProvider = FutureProvider.autoDispose<List<Json>>((ref) async => rowsOf((await apiGet(ref, '/exams/gap') as Map)['items']), retry: (_, _) => null);
final examsSettingsProvider =
    FutureProvider.autoDispose<Json>((ref) async => (await apiGet(ref, '/exams/settings') as Map).cast<String, Object?>(), retry: (_, _) => null);
final myExamsProvider = FutureProvider.autoDispose<List<Json>>((ref) async {
  final items = rowsOf((await apiGet(ref, '/exams/assignments') as Map)['items']);
  // The list came back, so there is a connection: send what was entered without one.
  try {
    await (await ref.read(examOutboxProvider.future))?.flush(ref.read(apiClientProvider));
    ref.invalidate(pendingExamCountProvider);
  } on Object {
    // Whatever stays in the outbox is shown by the banner and can be sent by hand.
  }
  return items;
}, retry: (_, _) => null);

/// The school admin's exam desk: who is ready, the gap between teachers and the committee, and the settings.
class ExamsAdminScreen extends StatelessWidget {
  const ExamsAdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.examsTitle),
          bottom: TabBar(tabs: [Tab(text: l10n.examsReadyTab), Tab(text: l10n.examsGapTab), Tab(text: l10n.examsSettingsTab)]),
        ),
        body: const TabBarView(children: [_Ready(), _Gap(), _Settings()]),
      ),
    );
  }
}

class _Ready extends ConsumerWidget {
  const _Ready();

  Future<void> _assign(BuildContext context, WidgetRef ref, Json student) async {
    final l10n = AppLocalizations.of(context)!;
    final staff = [for (final s in await ref.read(staffProvider.future)) if (s['role'] == 'teacher' || s['role'] == 'supervisor') s];
    if (!context.mounted || staff.isEmpty) return;
    final values = await showAdminForm(context, l10n.examsAssign, [
      FormItem('examiner_user_id', l10n.examsExaminer, choices: {for (final s in staff) s['user_id'] as String: s['display_name'] as String}),
    ]);
    if (values == null || !context.mounted) return;
    await sendChange(context, ref, (api) => api.post('/exams/assignments', data: {'student_id': student['student_id'], ...values}));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Loaded<List<Json>>(ref.watch(examsReadyProvider), (items) {
      if (items.isEmpty) return Center(child: Text(l10n.examsNoneReady));
      return ListView(children: [
        for (final s in items)
          ListTile(
            title: Text(s['full_name'] as String),
            subtitle: Text('${s['solid_pages']}'),
            trailing: FilledButton.tonal(key: Key('assign_${s['student_id']}'), onPressed: () => _assign(context, ref, s), child: Text(l10n.examsAssign)),
          ),
      ]);
    });
  }
}

class _Gap extends ConsumerWidget {
  const _Gap();

  String _n(Object? v) => v is num ? v.toStringAsFixed(1) : '-';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Loaded<List<Json>>(ref.watch(examsGapProvider), (items) {
      if (items.isEmpty) return Center(child: Text(l10n.examsNoGap));
      return ListView(children: [
        for (final r in items)
          ListTile(
            title: Text(r['student_name'] as String? ?? ''),
            subtitle: Text('${_n(r['teacher_average'])} / ${r['committee_score']}'),
            trailing: Text(_n(r['gap']), textDirection: TextDirection.ltr),
          ),
      ]);
    });
  }
}

class _Settings extends ConsumerStatefulWidget {
  const _Settings();

  @override
  ConsumerState<_Settings> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<_Settings> {
  int? _unit;
  final _mark = TextEditingController();
  bool _filled = false;

  @override
  void dispose() {
    _mark.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final mark = int.tryParse(_mark.text.trim());
    if (mark == null) return;
    await sendChange(context, ref, (api) => api.put('/exams/settings', data: {'unit_juz': _unit ?? 1, 'pass_mark': mark}), reload: [examsSettingsProvider]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Loaded<Json>(ref.watch(examsSettingsProvider), (s) {
      if (!_filled) {
        _filled = true;
        _unit = s['unit_juz'] as int;
        _mark.text = '${s['pass_mark']}';
      }
      return ListView(padding: const EdgeInsets.all(16), children: [
        Text(l10n.examsUnitJuz),
        SegmentedButton<int>(
          segments: const [ButtonSegment(value: 1, label: Text('1')), ButtonSegment(value: 5, label: Text('5'))],
          selected: {_unit ?? 1},
          onSelectionChanged: (v) => setState(() => _unit = v.first),
        ),
        const SizedBox(height: 16),
        TextField(key: const Key('pass_mark'), controller: _mark, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.examsPassMark)),
        const SizedBox(height: 16),
        FilledButton(key: const Key('save_settings'), onPressed: _save, child: Text(l10n.saveButton)),
      ]);
    });
  }
}

/// The examiner's own list, and the form that records a result. The id is made here, so sending it again is safe.
class MyExamsScreen extends ConsumerWidget {
  const MyExamsScreen({super.key});

  Future<void> _record(BuildContext context, WidgetRef ref, Json a) async {
    final l10n = AppLocalizations.of(context)!;
    final v = await showAdminForm(context, l10n.examsEnterResult, [
      FormItem('score', l10n.examsScore, number: true),
      FormItem('from_surah', l10n.examsFromSurah, number: true),
      FormItem('from_ayah', l10n.examsFromAyah, number: true),
      FormItem('to_surah', l10n.examsToSurah, number: true),
      FormItem('to_ayah', l10n.examsToAyah, number: true),
    ]);
    if (v == null || !context.mounted) return;
    var device = 'app';
    try {
      device = await ref.read(apiConfigProvider).deviceIdProvider().timeout(const Duration(seconds: 1));
    } on Object {
      // The web build has no stored device id; the server only needs something to tell devices apart.
    }
    final version = ref.read(apiConfigProvider).appVersion;
    if (!context.mounted) return;
    final payload = <String, Object?>{
      'id': newEventId(),
      'student_id': a['student_id'],
      'assignment_id': a['id'],
      'score': int.parse(v['score']!),
      'from_surah': int.parse(v['from_surah']!),
      'from_ayah': int.parse(v['from_ayah']!),
      'to_surah': int.parse(v['to_surah']!),
      'to_ayah': int.parse(v['to_ayah']!),
      'recorded_at': DateTime.now().toUtc().toIso8601String(),
      'device_id': device,
      'app_version': version,
    };
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(apiClientProvider).post<Object?>('/exams/results', data: payload);
      ref.invalidate(myExamsProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.doneMessage)));
    } on DioException catch (e) {
      // No reply at all means no connection: keep the result on the device. A refusal by the server is shown as it is.
      final box = e.response == null ? await ref.read(examOutboxProvider.future) : null;
      if (box == null) {
        messenger.showSnackBar(SnackBar(content: Text(adminErrorText(l10n, e))));
        return;
      }
      await box.enqueue(payload);
      ref.invalidate(pendingExamCountProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.examsSavedOffline)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.examsMyTitle)),
      body: Loaded<List<Json>>(ref.watch(myExamsProvider), (items) {
        final waiting = ref.watch(pendingExamCountProvider).value ?? 0;
        final banner = waiting == 0
            ? <Widget>[]
            : [
                MaterialBanner(
                  content: Text('${l10n.examsPendingBanner}: $waiting'),
                  actions: [
                    TextButton(
                      key: const Key('exams_sync'),
                      onPressed: () async {
                        await (await ref.read(examOutboxProvider.future))?.flush(ref.read(apiClientProvider));
                        ref.invalidate(pendingExamCountProvider);
                      },
                      child: Text(l10n.examsSendNow),
                    ),
                  ],
                ),
              ];
        if (items.isEmpty) return ListView(children: [...banner, Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(l10n.examsNoAssignments)))]);
        return ListView(children: [
          ...banner,
          for (final a in items)
            ListTile(
              title: Text(a['student_name'] as String? ?? '${a['student_id']}'),
              trailing: FilledButton(key: Key('record_${a['student_id']}'), onPressed: () => _record(context, ref, a), child: Text(l10n.examsEnterResult)),
            ),
        ]);
      }),
    );
  }
}
