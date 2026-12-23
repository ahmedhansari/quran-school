import 'dart:convert';

import 'package:drift/drift.dart';

import '../db/app_database.dart';
import 'sync_api.dart';

enum SyncError { offline, server, pendingForOtherSchool, disabled }

class SyncReport {
  int sent = 0;
  int rejected = 0;
  int received = 0;
  SyncError? error;
}

/// Sends the outbox, then brings the device up to date. Push always goes first so
/// that a pull never overtakes the teacher's own unsent records.
class SyncEngine {
  SyncEngine({
    required this.db,
    required this.api,
    required this.schoolId,
    required this.appVersion,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const batchSize = 500;

  final AppDatabase db;
  final SyncApi api;
  final String schoolId;
  final String appVersion;
  final DateTime Function() _clock;
  Future<SyncReport>? _running;

  /// Never throws for connection or server trouble; see [SyncReport.error].
  Future<SyncReport> sync() => _running ??= _run().whenComplete(() => _running = null);

  Future<SyncReport> _run() async {
    final report = SyncReport();
    try {
      final stored = await db.syncValue('school_id');
      if (stored != null && stored != schoolId) {
        if (await db.pendingCount() > 0) return report..error = SyncError.pendingForOtherSchool;
        await db.wipeAll();
      }
      await db.setSyncValue('school_id', schoolId);
      final deviceId = await db.deviceId();
      await _push(deviceId, report);
      await _pull(deviceId, report);
      await _fetchMushaf();
      await db.setSyncValue('last_sync_at', _clock().toUtc().toIso8601String());
    } on SyncNetworkException {
      report.error = SyncError.offline;
    } on SyncDisabledException {
      report.error = SyncError.disabled;
    } on Exception {
      report.error = SyncError.server;
    }
    return report;
  }

  Future<void> _push(String deviceId, SyncReport report) async {
    var after = 0;
    while (true) {
      final batch = await (db.select(db.outbox)
            ..where((t) => t.seq.isBiggerThanValue(after))
            ..orderBy([(t) => OrderingTerm.asc(t.seq)])
            ..limit(batchSize))
          .get();
      if (batch.isEmpty) return;
      final results = await api.push(
        deviceId: deviceId,
        appVersion: appVersion,
        events: [for (final item in batch) jsonDecode(item.payload) as Map<String, Object?>],
      );
      await db.transaction(() async {
        for (final result in results) {
          if (result.index < 0 || result.index >= batch.length) continue;
          final item = batch[result.index];
          final row = db.outbox.seq.equals(item.seq);
          if (result.status == PushStatus.rejected) {
            report.rejected++;
            await (db.update(db.outbox)..where((_) => row)).write(
              OutboxCompanion(attempts: Value(item.attempts + 1), lastError: Value(result.error)),
            );
          } else {
            report.sent++;
            await (db.delete(db.outbox)..where((_) => row)).go();
          }
        }
      });
      // Rejected (or unanswered) records stay queued without blocking the ones after them.
      after = batch.last.seq;
    }
  }

  Future<void> _pull(String deviceId, SyncReport report) async {
    var since = await db.syncValue('cursor');
    var restarted = false;
    while (true) {
      final known = await _heldHalaqaIds();
      final page = await api.pull(since: since, halaqaIds: [...known], deviceId: deviceId);
      // The cursor is by arrival time, so a halaqa assigned later would miss its
      // history: start over once when the roster shows one we did not have.
      final added = page.enrollments.any((e) => !known.contains(e['halaqa_id']));
      if (added && since != null && !restarted) {
        since = null;
        restarted = true;
        continue;
      }
      await _apply(page);
      report.received += page.recitationEvents.length + page.attendanceEvents.length;
      since = page.nextSince;
      if (!page.hasMore) return;
    }
  }

  /// Public reference data, downloaded once per edition.
  Future<void> _fetchMushaf() async {
    final code = await db.syncValue('mushaf_code');
    if (code == null || await db.syncValue('mushaf_bundle_code') == code) return;
    final bundle = await api.mushafBundle(code);
    await db.transaction(() async {
      await db.setSyncValue('mushaf_bundle', bundle);
      await db.setSyncValue('mushaf_bundle_code', code);
    });
  }

  Future<Set<String>> _heldHalaqaIds() async =>
      (jsonDecode(await db.syncValue('halaqa_ids') ?? '[]') as List).cast<String>().toSet();

  /// One page and its cursor are saved together, so a cut never skips records.
  Future<void> _apply(PullPage page) => db.transaction(() async {
        final removed = page.removedHalaqaIds;
        final held = await _heldHalaqaIds()
          ..addAll([for (final e in page.enrollments) e['halaqa_id'] as String])
          ..removeAll(removed);

        // Roster, plans and flags arrive whole, so they replace what was there.
        await db.delete(db.halaqat).go();
        await db.delete(db.students).go();
        await db.delete(db.enrollments).go();
        await db.delete(db.plans).go();
        await db.delete(db.featureFlags).go();
        if (removed.isNotEmpty) {
          await (db.delete(db.recitationEvents)..where((t) => t.halaqaId.isIn(removed))).go();
          await (db.delete(db.attendanceEvents)..where((t) => t.halaqaId.isIn(removed))).go();
        }

        await db.batch((batch) {
          batch.insertAll(db.halaqat, [
            for (final h in page.halaqat)
              HalaqatCompanion.insert(
                id: h['id'] as String,
                name: h['name'] as String,
                schedule: Value(jsonEncode(h['schedule'] ?? const <Object?>[])),
              ),
          ]);
          batch.insertAll(db.students, [
            for (final s in page.students)
              StudentsCompanion.insert(
                id: s['id'] as String,
                globalStudentId: s['global_student_id'] as String,
                fullName: s['full_name'] as String,
                gender: s['gender'] as String,
                birthDate: Value(s['birth_date'] as String?),
                status: s['status'] as String,
              ),
          ]);
          batch.insertAll(db.enrollments, [
            for (final e in page.enrollments)
              EnrollmentsCompanion.insert(
                id: e['id'] as String,
                studentId: e['student_id'] as String,
                halaqaId: e['halaqa_id'] as String,
                fromDate: e['from_date'] as String,
                toDate: Value(e['to_date'] as String?),
              ),
          ]);
          batch.insertAll(db.plans, [
            for (final p in page.plans)
              PlansCompanion.insert(
                studentId: p['student_id'] as String,
                direction: p['direction'] as String,
                startSurah: p['start_surah'] as int,
                startAyah: p['start_ayah'] as int,
                dailyNewAyahs: Value(_number(p['daily_new_ayahs'])),
                dailyNewLines: Value(_number(p['daily_new_lines'])),
                dailyNewThumns: Value(_number(p['daily_new_thumns'])),
                minorReviewPages: Value(_number(p['minor_review_pages'])),
                majorReviewJuz: Value(_number(p['major_review_juz'])),
                majorReviewThumns: Value(_number(p['major_review_thumns'])),
              ),
          ]);
          batch.insertAll(db.featureFlags, [
            for (final f in page.featureFlags.entries) FeatureFlagsCompanion.insert(feature: f.key, enabled: f.value),
          ]);
          // Events already on the device are left exactly as they are.
          batch.insertAll(
            db.recitationEvents,
            [
              for (final e in page.recitationEvents)
                if (!removed.contains(e['halaqa_id']))
                  RecitationEventsCompanion.insert(
                    id: e['id'] as String,
                    studentId: e['student_id'] as String,
                    halaqaId: e['halaqa_id'] as String,
                    teacherMembershipId: Value(e['teacher_membership_id'] as String?),
                    type: e['type'] as String,
                    correctsEventId: Value(e['corrects_event_id'] as String?),
                    mushafEditionId: e['mushaf_edition_id'] as String,
                    sessionSlot: Value(e['session_slot'] as int?),
                    fromSurah: e['from_surah'] as int,
                    fromAyah: e['from_ayah'] as int,
                    toSurah: e['to_surah'] as int,
                    toAyah: e['to_ayah'] as int,
                    grade: e['grade'] as int,
                    errorTags: Value(jsonEncode(e['error_tags'] ?? const [])),
                    note: Value(e['note'] as String?),
                    recordedAt: e['recorded_at'] as String,
                    receivedAt: Value(e['received_at'] as String?),
                  ),
            ],
            mode: InsertMode.insertOrIgnore,
          );
          batch.insertAll(
            db.attendanceEvents,
            [
              for (final e in page.attendanceEvents)
                if (!removed.contains(e['halaqa_id']))
                  AttendanceEventsCompanion.insert(
                    id: e['id'] as String,
                    studentId: e['student_id'] as String,
                    halaqaId: e['halaqa_id'] as String,
                    sessionDate: e['session_date'] as String,
                    sessionSlot: e['session_slot'] as int,
                    status: e['status'] as String,
                    recordedAt: e['recorded_at'] as String,
                    receivedAt: Value(e['received_at'] as String?),
                  ),
            ],
            mode: InsertMode.insertOrIgnore,
          );
        });

        if (page.school case final school?) {
          await db.setSyncValue('mushaf_edition_id', school['mushaf_edition_id'] as String);
          await db.setSyncValue('mushaf_code', school['mushaf_edition_code'] as String);
        }
        await db.setSyncValue('halaqa_ids', jsonEncode([...held]..sort()));
        await db.setSyncValue('cursor', page.nextSince);
      });

  static double? _number(Object? value) => (value as num?)?.toDouble();
}
