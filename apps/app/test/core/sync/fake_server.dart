import 'dart:math';

import 'package:quran_school_app/core/sync/sync_api.dart';

/// In-memory stand-in for `/sync/push` and `/sync/pull`: idempotent by id, like the real server.
class FakeServer implements SyncApi {
  final Map<String, Map<String, Object?>> stored = {};
  final List<int> batchSizes = [];
  final Set<String> rejectIds = {};
  int pushCalls = 0;

  /// Returns true to cut the connection before the server receives the batch.
  bool Function(int call)? failBefore;

  /// Returns true to store the batch and then lose the reply.
  bool Function(int call)? failAfter;

  final List<PullPage> pages = [];
  final List<({String? since, List<String> halaqaIds})> pulls = [];

  @override
  Future<List<PushResult>> push({required String deviceId, required String appVersion, required List<Map<String, Object?>> events}) async {
    final call = ++pushCalls;
    if (failBefore?.call(call) ?? false) throw const SyncNetworkException('offline');
    batchSizes.add(events.length);
    final results = <PushResult>[];
    for (var i = 0; i < events.length; i++) {
      final data = events[i]['data'] as Map<String, Object?>;
      final id = data['id'] as String;
      if (rejectIds.contains(id)) {
        results.add(PushResult(index: i, status: PushStatus.rejected, error: 'NOT_YOUR_HALAQA'));
      } else if (stored.containsKey(id)) {
        results.add(PushResult(index: i, status: PushStatus.duplicate));
      } else {
        stored[id] = events[i];
        results.add(PushResult(index: i, status: PushStatus.accepted));
      }
    }
    if (failAfter?.call(call) ?? false) throw const SyncNetworkException('reply lost');
    return results;
  }

  final List<String> bundleRequests = [];

  @override
  Future<String> mushafBundle(String code) async {
    bundleRequests.add(code);
    return '{"code":"$code"}';
  }

  @override
  Future<PullPage> pull({String? since, required List<String> halaqaIds, required String deviceId}) async {
    pulls.add((since: since, halaqaIds: halaqaIds));
    if (pages.isEmpty) return PullPage.empty(nextSince: since ?? 'start');
    return pages.removeAt(0);
  }
}

/// Deterministic random failures.
bool Function(int) flaky(int seed, double chance) {
  final random = Random(seed);
  return (_) => random.nextDouble() < chance;
}
