import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/database_providers.dart';
import 'halaqa_repository.dart';

export 'halaqa_repository.dart' show clockProvider;

/// In the order a tap moves through them.
const attendanceStatuses = ['present', 'absent', 'late', 'excused'];

/// The session nearest to [now] among today's in [schedule] (`[{day, slot, start_time}]`,
/// day 1 = Monday), or the first one when the schedule says nothing about today.
int currentSlot(String schedule, DateTime now) {
  var slot = 1;
  int? best;
  for (final entry in jsonDecode(schedule) as List) {
    if (entry is! Map || entry['day'] != now.weekday) continue;
    final start = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch('${entry['start_time']}');
    final candidate = entry['slot'];
    if (start == null || (candidate != 1 && candidate != 2)) continue;
    final away = (int.parse(start[1]!) * 60 + int.parse(start[2]!) - now.hour * 60 - now.minute).abs();
    if (best == null || away < best) {
      best = away;
      slot = candidate as int;
    }
  }
  return slot;
}

String sessionDateOf(DateTime now) => now.toIso8601String().substring(0, 10);

/// The standing status per (student, session): the event recorded last wins.
Map<(String, int), String> latestAttendance(List<AttendanceEvent> events) {
  final sorted = [...events]..sort((a, b) {
      final time = DateTime.parse(a.recordedAt).compareTo(DateTime.parse(b.recordedAt));
      return time != 0 ? time : a.id.compareTo(b.id);
    });
  return {for (final e in sorted) (e.studentId, e.sessionSlot): e.status};
}

class AttendanceDay {
  const AttendanceDay({required this.name, required this.date, required this.slot, required this.students, required this.recorded});
  final String name;
  final String date;

  /// The session picked from the schedule.
  final int slot;
  final List<Student> students;
  final Map<(String, int), String> recorded;
}

final attendanceDayProvider = StreamProvider.autoDispose.family<AttendanceDay, String>((ref, halaqaId) async* {
  final db = await ref.watch(localDatabaseProvider.future);
  if (db == null) return;
  final clock = ref.watch(clockProvider);
  final watched = db.customSelect('SELECT 1', readsFrom: {db.halaqat, db.students, db.enrollments, db.attendanceEvents}).watch();
  yield* watched.asyncMap((_) async {
    final now = clock();
    final date = sessionDateOf(now);
    final halaqa = await (db.select(db.halaqat)..where((t) => t.id.equals(halaqaId))).getSingleOrNull();
    final students = await enrolledStudents(db, halaqaId, date);
    final events = await (db.select(db.attendanceEvents)
          ..where((t) => t.halaqaId.equals(halaqaId) & t.sessionDate.equals(date)))
        .get();
    return AttendanceDay(
      name: halaqa?.name ?? '',
      date: date,
      slot: currentSlot(halaqa?.schedule ?? '[]', now),
      students: students,
      recorded: latestAttendance(events),
    );
  });
});
