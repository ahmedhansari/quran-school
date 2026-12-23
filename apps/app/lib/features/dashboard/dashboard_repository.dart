import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/db/database_providers.dart';
import '../guardian/guardian_repository.dart' show Json;

typedef DashboardKey = ({String schoolId, String range, String? halaqaId});

/// The numbers, and whether they are the last ones kept on the device.
typedef Dashboard = ({Json data, bool cached});

/// Reads the server, keeping the last answer so it can be shown without a connection. The web keeps nothing.
final dashboardProvider = FutureProvider.autoDispose.family<Dashboard, DashboardKey>(
  (ref, key) async {
    final api = ref.watch(apiClientProvider);
    final db = await ref.watch(localDatabaseProvider.future);
    final cacheKey = 'dashboard:${key.schoolId}:${key.range}:${key.halaqaId ?? ''}';
    try {
      final res = await api.get<Object?>(
        '/schools/${key.schoolId}/dashboard',
        queryParameters: {'range': key.range, if (key.halaqaId != null) 'halaqa_id': key.halaqaId},
      );
      final data = (res.data as Map).cast<String, Object?>();
      await db?.setMetaValue(cacheKey, jsonEncode(data));
      return (data: data, cached: false);
    } on DioException catch (e) {
      final saved = e.response == null ? await db?.getMetaValue(cacheKey) : null;
      if (saved == null) rethrow;
      return (data: (jsonDecode(saved) as Map).cast<String, Object?>(), cached: true);
    }
  },
  retry: (count, error) => null,
);
