import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/database_providers.dart';
import '../../core/progress/next_range.dart';
import 'attendance_repository.dart';

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

const recitationTypes = ['new', 'minor_review', 'major_review'];

/// A recitation of today, after corrections. [type] is the original's.
class TodayRecitation {
  const TodayRecitation({required this.id, required this.type, required this.range, required this.grade, required this.errorTags});
  final String id;
  final String type;
  final Range range;
  final int grade;
  final List<String> errorTags;
}

class StudentToday {
  const StudentToday({required this.id, required this.name, required this.plan, required this.today, required this.suggestions, this.attendance});
  final String id;
  final String name;
  final Plan? plan;
  final List<TodayRecitation> today;

  /// Status in the current session, `null` before the roll call.
  final String? attendance;

  /// Suggested range per type; `null` when there is nothing to suggest.
  final Map<String, Range?> suggestions;
}

class HalaqaToday {
  const HalaqaToday({required this.name, required this.students, required this.mushaf, required this.editionId});
  final String name;
  final List<StudentToday> students;

  /// `null` until the mushaf data was downloaded.
  final MushafData? mushaf;
  final String? editionId;
}

/// Watches the local database only, so the screen works without a connection.
Stream<T> _watch<T>(AppDatabase db, Future<T> Function() read) => db.customSelect('SELECT 1', readsFrom: {
      db.halaqat,
      db.students,
      db.enrollments,
      db.plans,
      db.recitationEvents,
      db.attendanceEvents,
      db.syncStateEntries,
    }).watch().asyncMap((_) => read());

final halaqatProvider = StreamProvider<List<HalaqatData>>((ref) async* {
  final db = await ref.watch(localDatabaseProvider.future);
  if (db == null) {
    yield const [];
    return;
  }
  yield* _watch(db, () => (db.select(db.halaqat)..orderBy([(t) => OrderingTerm.asc(t.name)])).get());
});


final halaqaTodayProvider = StreamProvider.family<HalaqaToday, String>((ref, halaqaId) async* {
  final db = await ref.watch(localDatabaseProvider.future);
  if (db == null) return;
  final clock = ref.watch(clockProvider);
  // Parsing the page tables once is enough; they change only with the edition.
  String? parsedFrom;
  MushafData? mushaf;

  yield* _watch(db, () async {
    final bundle = await db.syncValue('mushaf_bundle');
    if (bundle != parsedFrom) {
      parsedFrom = bundle;
      mushaf = bundle == null ? null : MushafData.fromBundle((jsonDecode(bundle) as Map).cast());
    }
    final now = clock();
    final halaqa = await (db.select(db.halaqat)..where((t) => t.id.equals(halaqaId))).getSingleOrNull();
    final date = now.toIso8601String().substring(0, 10);
    final students = await enrolledStudents(db, halaqaId, date);
    final enrolled = [for (final s in students) s.id];
    final slot = currentSlot(halaqa?.schedule ?? '[]', now);
    final attendance = latestAttendance(await (db.select(db.attendanceEvents)
          ..where((t) => t.halaqaId.equals(halaqaId) & t.sessionDate.equals(date)))
        .get());
    final plans = {for (final p in await db.select(db.plans).get()) p.studentId: p};
    final events = await (db.select(db.recitationEvents)..where((t) => t.studentId.isIn(enrolled))).get();

    return HalaqaToday(
      name: halaqa?.name ?? '',
      mushaf: mushaf,
      editionId: await db.syncValue('mushaf_edition_id'),
      students: [
        for (final s in students)
          _student(s, plans[s.id], [for (final e in events) if (e.studentId == s.id) e], mushaf, now, attendance[(s.id, slot)]),
      ],
    );
  });
});

/// The halaqa's students on [date], by name.
Future<List<Student>> enrolledStudents(AppDatabase db, String halaqaId, String date) async {
  final ids = [
    for (final e in await (db.select(db.enrollments)..where((t) => t.halaqaId.equals(halaqaId))).get())
      if (e.toDate == null || e.toDate!.substring(0, 10).compareTo(date) > 0) e.studentId,
  ];
  return (db.select(db.students)
        ..where((t) => t.id.isIn(ids))
        ..orderBy([(t) => OrderingTerm.asc(t.fullName)]))
      .get();
}

StudentToday _student(
    Student student, Plan? plan, List<RecitationEvent> rows, MushafData? mushaf, DateTime now, String? attendance) {
  final events = [
    for (final e in rows)
      RangeEvent(
        id: e.id,
        type: e.type,
        from: (e.fromSurah, e.fromAyah),
        to: (e.toSurah, e.toAyah),
        grade: e.grade,
        recordedAt: e.recordedAt,
        correctsEventId: e.correctsEventId,
      ),
  ];
  final byId = {for (final e in rows) e.id: e};
  bool isToday(String recordedAt) {
    final t = DateTime.parse(recordedAt).toLocal();
    return t.year == now.year && t.month == now.month && t.day == now.day;
  }

  // Tags of the latest correction, if any, otherwise of the original.
  final corrections = [for (final e in rows) if (e.type == 'correction') e]
    ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  final tags = {for (final c in corrections) c.correctsEventId!: c.errorTags};

  final rules = plan == null
      ? null
      : PlanRules(
          backward: plan.direction == 'backward',
          start: (plan.startSurah, plan.startAyah),
          dailyNewAyahs: plan.dailyNewAyahs?.toInt(),
          dailyNewLines: plan.dailyNewLines?.toInt(),
          dailyNewThumns: plan.dailyNewThumns?.toInt(),
          minorReviewPages: plan.minorReviewPages?.toInt() ?? 0,
          majorReviewJuz: plan.majorReviewJuz ?? 0,
          majorReviewThumns: plan.majorReviewThumns?.toInt(),
        );
  // Today's own records must not move today's suggestion forward.
  final earlier = effectiveEvents(events).where((e) => !isToday(e.recordedAt)).toList();

  return StudentToday(
    id: student.id,
    name: student.fullName,
    plan: plan,
    attendance: attendance,
    today: [
      for (final e in effectiveEvents(events))
        if (isToday(e.recordedAt))
          TodayRecitation(
            id: e.id,
            type: e.type,
            range: (from: e.from, to: e.to),
            grade: e.grade,
            errorTags: (jsonDecode(tags[e.id] ?? byId[e.id]!.errorTags) as List).cast(),
          ),
    ],
    suggestions: {
      for (final type in recitationTypes)
        type: rules == null || mushaf == null ? null : suggestNextRange(mushaf, rules, earlier, type),
    },
  );
}

extension RangeText on MushafData {
  String describe(Range r) {
    String name(int s) => s < names.length ? names[s] : '$s';
    final (s1, a1) = r.from;
    final (s2, a2) = r.to;
    return s1 == s2 ? '${name(s1)} $a1–$a2' : '${name(s1)} $a1 – ${name(s2)} $a2';
  }

  /// Both ends exist and the end does not come before the start.
  bool isValidRange(Range r) {
    final from = indexOf(r.from);
    final to = indexOf(r.to);
    return from != null && to != null && to >= from;
  }
}
