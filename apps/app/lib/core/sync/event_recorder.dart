import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';

const _types = {'new', 'minor_review', 'major_review', 'correction'};
const _errorTags = {'hifz', 'tajweed', 'tashkeel', 'hesitation'};
const _statuses = {'present', 'absent', 'late', 'excused'};

/// A position in the mushaf: (surah, ayah).
typedef AyahRef = (int, int);

/// Saves a record on the device and queues it for sending, in one transaction.
class EventRecorder {
  EventRecorder(this.db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final AppDatabase db;
  final DateTime Function() _clock;

  Future<String> recitation({
    required String studentId,
    required String halaqaId,
    required String type,
    required AyahRef from,
    required AyahRef to,
    required int grade,
    required String editionId,
    String? correctsEventId,
    int? sessionSlot,
    List<String> errorTags = const [],
    String? note,
  }) async {
    _check(_types.contains(type), 'type');
    _check((type == 'correction') == (correctsEventId != null), 'correctsEventId');
    _check(grade >= 1 && grade <= 5, 'grade');
    _check(_isAyah(from), 'from');
    _check(_isAyah(to), 'to');
    _check(sessionSlot == null || sessionSlot == 1 || sessionSlot == 2, 'sessionSlot');
    _check(errorTags.every(_errorTags.contains), 'errorTags');
    _check(note == null || note.length <= 500, 'note');

    final id = const Uuid().v7();
    final recordedAt = _now();
    await db.transaction(() async {
      await db.into(db.recitationEvents).insert(
            RecitationEventsCompanion.insert(
              id: id,
              studentId: studentId,
              halaqaId: halaqaId,
              type: type,
              correctsEventId: Value(correctsEventId),
              mushafEditionId: editionId,
              sessionSlot: Value(sessionSlot),
              fromSurah: from.$1,
              fromAyah: from.$2,
              toSurah: to.$1,
              toAyah: to.$2,
              grade: grade,
              errorTags: Value(jsonEncode(errorTags)),
              note: Value(note),
              recordedAt: recordedAt,
            ),
          );
      await _queue('recitation', id, {
        'id': id,
        'student_id': studentId,
        'halaqa_id': halaqaId,
        'type': type,
        'corrects_event_id': correctsEventId,
        'mushaf_edition_id': editionId,
        'session_slot': sessionSlot,
        'from_surah': from.$1,
        'from_ayah': from.$2,
        'to_surah': to.$1,
        'to_ayah': to.$2,
        'grade': grade,
        'error_tags': errorTags,
        'note': note,
        'recorded_at': recordedAt,
      });
    });
    return id;
  }

  Future<String> attendance({
    required String studentId,
    required String halaqaId,
    required String sessionDate,
    required String status,
    int sessionSlot = 1,
  }) async {
    _check(_statuses.contains(status), 'status');
    _check(RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(sessionDate), 'sessionDate');
    _check(sessionSlot == 1 || sessionSlot == 2, 'sessionSlot');

    final id = const Uuid().v7();
    final recordedAt = _now();
    await db.transaction(() async {
      await db.into(db.attendanceEvents).insert(
            AttendanceEventsCompanion.insert(
              id: id,
              studentId: studentId,
              halaqaId: halaqaId,
              sessionDate: sessionDate,
              sessionSlot: sessionSlot,
              status: status,
              recordedAt: recordedAt,
            ),
          );
      await _queue('attendance', id, {
        'id': id,
        'student_id': studentId,
        'halaqa_id': halaqaId,
        'session_date': sessionDate,
        'session_slot': sessionSlot,
        'status': status,
        'recorded_at': recordedAt,
      });
    });
    return id;
  }

  Future<void> _queue(String entity, String id, Map<String, Object?> data) =>
      db.into(db.outbox).insert(
            OutboxCompanion.insert(
              entityType: entity,
              entityId: id,
              payload: jsonEncode({'entity': entity, 'schema_version': 1, 'data': data}),
              createdAtMs: _clock().millisecondsSinceEpoch,
            ),
          );

  String _now() => _clock().toUtc().toIso8601String();

  static bool _isAyah(AyahRef ref) => ref.$1 >= 1 && ref.$1 <= 114 && ref.$2 >= 1 && ref.$2 <= 286;

  static void _check(bool ok, String field) {
    if (!ok) throw ArgumentError('Invalid $field');
  }
}
