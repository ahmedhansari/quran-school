import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../admin/admin_form.dart';
import 'module_api.dart';

final threadsProvider =
    FutureProvider.autoDispose<List<Json>>((ref) async => rowsOf((await apiGet(ref, '/messaging/threads') as Map)['items']), retry: (_, _) => null);

final messagesProvider = FutureProvider.autoDispose.family<List<Json>, String>(
    (ref, id) async => rowsOf((await apiGet(ref, '/messaging/threads/$id/messages') as Map)['items']),
    retry: (_, _) => null);

final contactsProvider =
    FutureProvider.autoDispose<List<Json>>((ref) async => rowsOf((await apiGet(ref, '/messaging/contacts') as Map)['items']), retry: (_, _) => null);

/// The conversations of the signed-in person. Only a guardian starts one (FR-052b).
class ThreadsScreen extends ConsumerWidget {
  const ThreadsScreen({super.key, required this.canStart});
  final bool canStart;

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final contacts = await ref.read(contactsProvider.future);
    if (!context.mounted || contacts.isEmpty) return;
    // One choice per child and person to write to: the administration, or a current teacher of that child.
    final options = <String, String>{};
    for (final c in contacts) {
      options['${c['student_id']}|'] = '${c['student_name']} — ${l10n.messagingWithAdmin}';
      for (final t in rowsOf(c['teachers'])) {
        options['${c['student_id']}|${t['user_id']}'] = '${c['student_name']} — ${t['name']}';
      }
    }
    final v = await showAdminForm(context, l10n.messagingNew, [
      FormItem('target', l10n.messagingTo, choices: options, initial: options.keys.first),
    ]);
    if (v == null || !context.mounted) return;
    final parts = v['target']!.split('|');
    await sendChange(
      context,
      ref,
      (api) => api.post('/messaging/threads', data: {'student_id': parts[0], if (parts[1].isNotEmpty) 'teacher_user_id': parts[1]}),
      reload: [threadsProvider],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.messagingTitle)),
      floatingActionButton: canStart ? FloatingActionButton(key: const Key('thread_new'), onPressed: () => _start(context, ref), child: const Icon(Icons.add_comment_outlined)) : null,
      body: Loaded<List<Json>>(ref.watch(threadsProvider), (items) {
        return ListView(children: [
          Padding(padding: const EdgeInsets.all(12), child: Text(l10n.messagingReviewNotice, style: Theme.of(context).textTheme.bodySmall)),
          if (items.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(l10n.messagingNone))),
          for (final t in items)
            ListTile(
              key: Key('thread_${t['id']}'),
              title: Text(t['student_name'] as String),
              subtitle: Text(((t['last_message'] as Map?)?['body'] as String?) ?? (t['with_administration'] == true ? l10n.messagingWithAdmin : ''), maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: (t['unread'] as int? ?? 0) > 0 ? Badge(label: Text('${t['unread']}')) : null,
              onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ChatScreen(thread: t))).then((_) => ref.invalidate(threadsProvider)),
            ),
        ]);
      }),
    );
  }
}

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.thread});
  final Json thread;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _text = TextEditingController();

  String get _id => widget.thread['id'] as String;

  @override
  void initState() {
    super.initState();
    // Opening a conversation marks it read; a failure here must not stop reading it.
    Future.microtask(() async {
      try {
        await ref.read(apiClientProvider).post('/messaging/threads/$_id/read', data: <String, Object>{});
      } on Object {
        // Nothing to do: the unread count simply stays until the next open.
      }
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty) return;
    // The id is made here, so sending the same message twice cannot show it twice (rule 4).
    final id = newEventId();
    final ok = await sendChange(context, ref, (api) => api.post('/messaging/threads/$_id/messages', data: {'id': id, 'body': body}), reload: [messagesProvider(_id), threadsProvider]);
    if (ok) _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final canSend = widget.thread['can_send'] == true;
    return Scaffold(
      appBar: AppBar(title: Text(widget.thread['student_name'] as String)),
      body: Column(children: [
        if (widget.thread['teacher_available'] == false) Container(width: double.infinity, color: Theme.of(context).colorScheme.secondaryContainer, padding: const EdgeInsets.all(8), child: Text(l10n.messagingTeacherAway)),
        Expanded(
          child: Loaded<List<Json>>(ref.watch(messagesProvider(_id)), (items) => ListView(padding: const EdgeInsets.all(12), children: [
                for (final m in items) Card(child: ListTile(title: Text(m['body'] as String), subtitle: Text((m['created_at'] as String).substring(0, 16).replaceAll('T', ' '), textDirection: TextDirection.ltr))),
              ])),
        ),
        if (!canSend)
          Padding(padding: const EdgeInsets.all(12), child: Text(l10n.messagingClosed))
        else
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              Expanded(child: TextField(key: const Key('message_field'), controller: _text, maxLength: 1000, decoration: InputDecoration(hintText: l10n.messagingWrite, counterText: ''))),
              IconButton(key: const Key('message_send'), tooltip: l10n.messagingSend, onPressed: _send, icon: const Icon(Icons.send)),
            ]),
          ),
      ]),
    );
  }
}
