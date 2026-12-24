import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../admin/admin_repository.dart' show adminErrorText;
export '../guardian/guardian_repository.dart' show Json, rowsOf;


/// The optional modules talk to the server only: nothing of them is kept on the device or in the web build.
Future<Object?> apiGet(Ref ref, String path, [Map<String, Object?>? query]) async =>
    (await ref.watch(apiClientProvider).get<Object?>(path, queryParameters: query)).data;

/// A new id made on this device, so a retry of the same record is recognised by the server (rule 4).
String newEventId() => const Uuid().v7();

/// Sends one change, says what happened, and tells whether it went through.
Future<bool> sendChange(BuildContext context, WidgetRef ref, Future<Response<Object?>> Function(Dio api) call, {List<ProviderOrFamily> reload = const []}) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  try {
    await call(ref.read(apiClientProvider));
    for (final p in reload) {
      container.invalidate(p);
    }
    messenger.showSnackBar(SnackBar(content: Text(l10n.doneMessage)));
    return true;
  } on DioException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(adminErrorText(l10n, e))));
    return false;
  }
}

/// Loading, failure and content of a list read from the server.
class Loaded<T> extends StatelessWidget {
  const Loaded(this.value, this.builder, {super.key});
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
