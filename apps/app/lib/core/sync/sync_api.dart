import 'package:dio/dio.dart';

import '../api/api_error.dart';

/// The server could not be reached, or its reply never arrived. Safe to retry.
class SyncNetworkException implements Exception {
  const SyncNetworkException(this.message);
  final String message;

  @override
  String toString() => 'SyncNetworkException: $message';
}

/// The school has not been switched on for the daily record (T270). Records stay on the device.
class SyncDisabledException implements Exception {
  const SyncDisabledException();
}

enum PushStatus { accepted, duplicate, rejected }

class PushResult {
  const PushResult({required this.index, required this.status, this.error});
  final int index;
  final PushStatus status;
  final String? error;
}

typedef Row = Map<String, Object?>;

class PullPage {
  const PullPage({
    required this.students,
    required this.enrollments,
    required this.plans,
    required this.recitationEvents,
    required this.attendanceEvents,
    required this.featureFlags,
    required this.removedHalaqaIds,
    required this.nextSince,
    required this.hasMore,
    this.halaqat = const [],
    this.school,
  });

  const PullPage.empty({required this.nextSince})
      : students = const [],
        enrollments = const [],
        plans = const [],
        recitationEvents = const [],
        attendanceEvents = const [],
        featureFlags = const {},
        removedHalaqaIds = const [],
        halaqat = const [],
        school = null,
        hasMore = false;

  factory PullPage.fromJson(Map<String, Object?> json) {
    final changes = json['changes'] as Map<String, Object?>;
    List<Row> rows(String key) => (changes[key] as List).cast<Row>();
    return PullPage(
      students: rows('students'),
      enrollments: rows('enrollments'),
      halaqat: rows('halaqat'),
      school: (changes['school'] as Map?)?.cast<String, Object?>(),
      plans: rows('plans'),
      recitationEvents: rows('recitation_events'),
      attendanceEvents: rows('attendance_events'),
      featureFlags: (changes['feature_flags'] as Map).cast<String, bool>(),
      removedHalaqaIds: ((json['removed'] as Map)['halaqa_ids'] as List).cast<String>(),
      nextSince: json['next_since'] as String,
      hasMore: json['has_more'] as bool,
    );
  }

  final List<Row> students;
  final List<Row> halaqat;
  final Row? school;
  final List<Row> enrollments;
  final List<Row> plans;
  final List<Row> recitationEvents;
  final List<Row> attendanceEvents;
  final Map<String, bool> featureFlags;
  final List<String> removedHalaqaIds;
  final String nextSince;
  final bool hasMore;
}

abstract interface class SyncApi {
  Future<List<PushResult>> push({required String deviceId, required String appVersion, required List<Row> events});

  Future<PullPage> pull({String? since, required List<String> halaqaIds, required String deviceId});

  /// The mushaf page tables of [code], as JSON text.
  Future<String> mushafBundle(String code);
}

/// `/sync/push` and `/sync/pull` over the app's configured [Dio] client.
class HttpSyncApi implements SyncApi {
  const HttpSyncApi(this.dio);
  final Dio dio;

  @override
  Future<List<PushResult>> push({required String deviceId, required String appVersion, required List<Row> events}) =>
      _call(() async {
        final response = await dio.post<Map<String, Object?>>(
          '/sync/push',
          data: {'device_id': deviceId, 'app_version': appVersion, 'events': events},
        );
        return [
          for (final r in (response.data!['results'] as List).cast<Row>())
            PushResult(
              index: r['index'] as int,
              status: PushStatus.values.byName(r['status'] as String),
              error: r['error'] as String?,
            ),
        ];
      });

  @override
  Future<PullPage> pull({String? since, required List<String> halaqaIds, required String deviceId}) => _call(() async {
        final response = await dio.get<Map<String, Object?>>(
          '/sync/pull',
          queryParameters: {
            'since': ?since,
            if (halaqaIds.isNotEmpty) 'halaqa_ids': halaqaIds.join(','),
            'device_id': deviceId,
          },
        );
        return PullPage.fromJson(response.data!);
      });

  @override
  Future<String> mushafBundle(String code) => _call(() async {
        final response = await dio.get<String>('/mushaf/editions/$code/bundle', options: Options(responseType: ResponseType.plain));
        return response.data!;
      });

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      if (error.response == null) throw SyncNetworkException(error.message ?? error.type.name);
      if (ApiException.fromDioException(error).code == 'FEATURE_DISABLED') throw const SyncDisabledException();
      rethrow;
    }
  }
}
