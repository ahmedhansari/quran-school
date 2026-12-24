import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/database_providers.dart';
import '../guardian/guardian_repository.dart' show Json;

/// Exam results waiting for a connection. They live in the encrypted local database (never on web) and keep the
/// id made on the device, so sending one twice is harmless (rule 4).
class ExamOutbox {
  ExamOutbox(this._db);
  final AppDatabase _db;

  Future<void> enqueue(Json payload) => _db.into(_db.pendingExamResults).insert(
        PendingExamResultsCompanion.insert(id: payload['id']! as String, payload: jsonEncode(payload), createdAt: DateTime.now().toUtc().toIso8601String()),
        mode: InsertMode.insertOrIgnore,
      );

  Future<List<Json>> pending() async {
    final rows = await (_db.select(_db.pendingExamResults)..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(t.id)])).get();
    return [for (final r in rows) (jsonDecode(r.payload) as Map).cast<String, Object?>()];
  }

  Future<int> count() async => (await _db.select(_db.pendingExamResults).get()).length;

  /// Sends the waiting results in order and returns how many are left. No connection stops the run; a result the
  /// server refuses stays, and does not hold up the ones after it.
  Future<int> flush(Dio api) async {
    for (final payload in await pending()) {
      try {
        await api.post<Object?>('/exams/results', data: payload);
        await (_db.delete(_db.pendingExamResults)..where((t) => t.id.equals(payload['id']! as String))).go();
      } on DioException catch (e) {
        if (e.response == null) break;
      }
    }
    return count();
  }
}

/// Null on web and wherever the local database cannot be opened: there the result must go straight to the server.
final examOutboxProvider = FutureProvider<ExamOutbox?>((ref) async {
  try {
    final db = await ref.watch(localDatabaseProvider.future);
    return db == null ? null : ExamOutbox(db);
  } on Object {
    return null;
  }
});

final pendingExamCountProvider = FutureProvider.autoDispose<int>((ref) async => (await ref.watch(examOutboxProvider.future))?.count() ?? 0);
