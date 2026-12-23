import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../guardian/guardian_repository.dart' show Json, rowsOf;

/// School management talks to the server only: nothing here is kept on the device (the web build included).
typedef StudentsKey = ({String q, int page});
typedef StudentsPage = ({List<Json> items, int total, int pageSize});

Future<Object?> _get(Ref ref, String path, [Map<String, Object?>? query]) async =>
    (await ref.watch(apiClientProvider).get<Object?>(path, queryParameters: query)).data;

final adminStudentsProvider = FutureProvider.autoDispose.family<StudentsPage, StudentsKey>(
  (ref, key) async {
    final data = (await _get(ref, '/students', {'page': key.page, if (key.q.isNotEmpty) 'q': key.q}) as Map).cast<String, Object?>();
    return (items: rowsOf(data['items']), total: data['total'] as int, pageSize: data['page_size'] as int);
  },
  retry: (_, _) => null,
);

final adminHalaqatProvider = FutureProvider.autoDispose<List<Json>>((ref) async => rowsOf(await _get(ref, '/halaqat')), retry: (_, _) => null);

final staffProvider =
    FutureProvider.autoDispose<List<Json>>((ref) async => rowsOf((await _get(ref, '/staff') as Map)['items']), retry: (_, _) => null);

/// The Arabic sentence for a failed request.
String adminErrorText(AppLocalizations l10n, Object error) => l10n.adminError(switch (error) {
      DioException(response: null) => 'OFFLINE',
      DioException e => ApiException.fromDioException(e).code,
      _ => 'other',
    });
