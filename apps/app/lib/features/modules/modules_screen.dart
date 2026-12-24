import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/flags/feature_flags.dart';
import '../../l10n/app_localizations.dart';
import 'exams_screens.dart';
import 'module_api.dart';
import 'messaging_screens.dart';
import 'staff_attendance_screen.dart';
import 'transfers_screens.dart';
import 'waiting_list_screen.dart';

/// The optional modules a school admin may use: only those the school has switched on.
class ModulesScreen extends ConsumerWidget {
  const ModulesScreen({super.key, required this.schoolId});
  final String schoolId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    void open(Widget screen) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
    final modules = [
      ('exams', l10n.examsTitle, Icons.fact_check_outlined, () => open(const ExamsAdminScreen())),
      ('staff_attendance', l10n.staffAttendanceTitle, Icons.badge_outlined, () => open(const StaffAttendanceScreen())),
      ('messaging', l10n.messagingTitle, Icons.forum_outlined, () => open(const ThreadsScreen(canStart: false))),
      ('transfers', l10n.transfersTitle, Icons.swap_horiz, () => open(const TransfersScreen())),
      ('waiting_list', l10n.waitingListTitle, Icons.hourglass_empty, () => open(const WaitingListScreen())),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.modulesTitle)),
      body: Loaded<Set<String>>(ref.watch(enabledFeaturesProvider(schoolId)), (on) {
        final shown = [for (final m in modules) if (on.contains(m.$1)) m];
        if (shown.isEmpty) return Center(child: Text(l10n.modulesNone));
        return ListView(padding: const EdgeInsets.all(12), children: [
          for (final m in shown)
            Card(child: ListTile(key: Key('module_${m.$1}'), leading: Icon(m.$3), title: Text(m.$2), onTap: m.$4)),
        ]);
      }),
    );
  }
}
