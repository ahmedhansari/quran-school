import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/core/sync/event_recorder.dart';
import 'package:quran_school_app/core/sync/sync_api.dart';
import 'package:quran_school_app/core/sync/sync_engine.dart';

import 'fake_server.dart';

Map<String, Object?> student(String id) => {'id': id, 'global_student_id': 'g-$id', 'full_name': 'طالب $id', 'gender': 'm', 'birth_date': null, 'status': 'active'};
Map<String, Object?> enrollment(String student, String halaqa) => {'id': 'en-$student-$halaqa', 'student_id': student, 'halaqa_id': halaqa, 'from_date': '2026-12-01T00:00:00.000Z', 'to_date': null};
Map<String, Object?> plan(String student) => {
      'student_id': student, 'direction': 'forward', 'start_surah': 1, 'start_ayah': 1, 'daily_new_ayahs': 5, 'daily_new_lines': null,
      'daily_new_thumns': null, 'minor_review_pages': 2, 'major_review_juz': 1.5, 'major_review_thumns': null,
    };
Map<String, Object?> event(String id, String student, String halaqa) => {
      'id': id, 'student_id': student, 'halaqa_id': halaqa, 'teacher_membership_id': 'm-1', 'type': 'new', 'corrects_event_id': null,
      'mushaf_edition_id': 'ed-1', 'session_slot': null, 'from_surah': 2, 'from_ayah': 1, 'to_surah': 2, 'to_ayah': 5, 'grade': 4,
      'error_tags': <String>['tajweed'], 'note': null, 'recorded_at': '2026-12-20T08:00:00.000Z', 'received_at': '2026-12-20T08:00:01.000000Z',
    };
Map<String, Object?> att(String id, String student, String halaqa) => {
      'id': id, 'student_id': student, 'halaqa_id': halaqa, 'session_date': '2026-12-20', 'session_slot': 1, 'status': 'present',
      'recorded_at': '2026-12-20T08:00:00.000Z', 'received_at': '2026-12-20T08:00:01.000000Z',
    };

PullPage page({
  List<(String, String)> roster = const [('s1', 'h1')],
  List<Map<String, Object?>> recitations = const [],
  List<Map<String, Object?>> attendances = const [],
  List<String> removed = const [],
  String next = 'c1',
  bool more = false,
}) =>
    PullPage(
      students: [for (final s in {for (final r in roster) r.$1}) student(s)],
      enrollments: [for (final r in roster) enrollment(r.$1, r.$2)],
      plans: [for (final s in {for (final r in roster) r.$1}) plan(s)],
      recitationEvents: recitations,
      attendanceEvents: attendances,
      featureFlags: const {'guardian_portal': true},
      removedHalaqaIds: removed,
      nextSince: next,
      hasMore: more,
    );

void main() {
  late AppDatabase db;
  late FakeServer server;
  final now = DateTime.utc(2026, 12, 22, 8);

  SyncEngine engine({String school = 'school-1'}) =>
      SyncEngine(db: db, api: server, schoolId: school, appVersion: '1.0.0', clock: () => now);
  Future<List<String>> eventIds() async => [for (final e in await db.select(db.recitationEvents).get()) e.id]..sort();

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    server = FakeServer();
  });
  tearDown(() => db.close());

  test('stores roster, plans, events and flags, and follows every page', () async {
    server.pages.addAll([
      page(recitations: [event('e1', 's1', 'h1')], next: 'c1', more: true),
      page(recitations: [event('e2', 's1', 'h1')], attendances: [att('a1', 's1', 'h1')], next: 'c2'),
    ]);
    final report = await engine().sync();
    expect((report.received, report.error), (3, null));
    expect((await db.select(db.students).get()).single.fullName, 'طالب s1');
    expect((await db.select(db.plans).get()).single.majorReviewJuz, 1.5);
    expect(await eventIds(), ['e1', 'e2']);
    expect(await db.select(db.attendanceEvents).get(), hasLength(1));
    expect((await db.select(db.featureFlags).get()).single.enabled, isTrue);
    expect([for (final p in server.pulls) p.since], [null, 'c1']);
    await engine().sync();
    expect(server.pulls.last.since, 'c2');
    expect(server.pulls.last.halaqaIds, ['h1']);
  });

  test('never rewrites an event it already has', () async {
    final id = await EventRecorder(db, clock: () => now).recitation(studentId: 's1', halaqaId: 'h1', type: 'new', from: const (2, 1), to: const (2, 5), grade: 5, editionId: 'ed-1');
    server.pages.add(page(recitations: [event(id, 's1', 'h1')]));
    await engine().sync();
    expect((await db.select(db.recitationEvents).get()).single.grade, 5);
  });

  test('deletes the data of a halaqa the teacher no longer has, but not unsent work', () async {
    server.pages.add(page(roster: [('s1', 'h1'), ('s2', 'h2')], recitations: [event('e1', 's1', 'h1'), event('e2', 's2', 'h2')], attendances: [att('a2', 's2', 'h2')]));
    await engine().sync();
    final unsent = await EventRecorder(db, clock: () => now).recitation(studentId: 's2', halaqaId: 'h2', type: 'new', from: const (2, 1), to: const (2, 5), grade: 5, editionId: 'ed-1');
    server.rejectIds.add(unsent);
    server.pages.add(page(removed: ['h2'], next: 'c9'));
    await engine().sync();
    expect([for (final s in await db.select(db.students).get()) s.id], ['s1']);
    expect([for (final p in await db.select(db.plans).get()) p.studentId], ['s1']);
    expect(await eventIds(), ['e1']);
    expect(await db.select(db.attendanceEvents).get(), isEmpty);
    expect((await db.select(db.outbox).get()).single.entityId, unsent);
  });

  test('a newly assigned halaqa gets its older events: the cursor starts over once', () async {
    server.pages.add(page(next: 'c1'));
    await engine().sync();
    server.pages.addAll([
      page(roster: [('s1', 'h1'), ('s3', 'h3')], next: 'c2'),
      page(roster: [('s1', 'h1'), ('s3', 'h3')], recitations: [event('old', 's3', 'h3')], next: 'c3'),
    ]);
    await engine().sync();
    expect([for (final p in server.pulls) p.since], [null, 'c1', null]);
    expect(await eventIds(), ['old']);
  });

  test('does not mix two schools: refuses while work is unsent, otherwise starts clean', () async {
    server.pages.add(page(recitations: [event('e1', 's1', 'h1')]));
    await engine().sync();
    await EventRecorder(db, clock: () => now).attendance(studentId: 's1', halaqaId: 'h1', sessionDate: '2026-12-22', status: 'present');
    final blocked = await engine(school: 'school-2').sync();
    expect(blocked.error, SyncError.pendingForOtherSchool);
    expect(await db.pendingCount(), 1);
    await engine().sync();
    server.pages.add(page(roster: const [], next: 'z'));
    await engine(school: 'school-2').sync();
    expect(await db.select(db.students).get(), isEmpty);
    expect(await eventIds(), isEmpty);
    expect(server.pulls.last.since, isNull);
  });

  test('sign-out refuses to drop unsent work unless told to; a revoked device is wiped', () async {
    server.pages.add(page(recitations: [event('e1', 's1', 'h1')]));
    await engine().sync();
    await EventRecorder(db, clock: () => now).attendance(studentId: 's1', halaqaId: 'h1', sessionDate: '2026-12-22', status: 'present');
    await expectLater(db.wipeForSignOut(), throwsA(isA<PendingEventsException>()));
    expect(await db.select(db.students).get(), isNotEmpty);
    final device = await db.deviceId();
    await db.wipeAll();
    for (final table in <TableInfo<Table, Object?>>[db.students, db.enrollments, db.plans, db.recitationEvents, db.attendanceEvents, db.outbox, db.featureFlags]) {
      expect(await db.select(table).get(), isEmpty, reason: table.actualTableName);
    }
    expect(await db.deviceId(), device);
  });

  test('keeps halaqa names and the school mushaf, downloading its data once', () async {
    PullPage withSchool() => PullPage(
          students: const [], enrollments: const [], plans: const [], recitationEvents: const [], attendanceEvents: const [],
          featureFlags: const {}, removedHalaqaIds: const [], nextSince: 'c', hasMore: false,
          halaqat: const [{'id': 'h1', 'name': 'حلقة الفجر', 'schedule': <Object?>[{'day': 3, 'slot': 1, 'start_time': '07:00'}]}],
          school: const {'mushaf_edition_id': 'ed-1', 'mushaf_edition_code': 'qalun-libya'},
        );
    server.pages.addAll([withSchool(), withSchool()]);
    await engine().sync();
    await engine().sync();
    expect((await db.select(db.halaqat).get()).single.name, 'حلقة الفجر');
    expect((await db.select(db.halaqat).get()).single.schedule, '[{"day":3,"slot":1,"start_time":"07:00"}]');
    expect(await db.syncValue('mushaf_edition_id'), 'ed-1');
    expect(await db.syncValue('mushaf_bundle'), '{"code":"qalun-libya"}');
    expect(server.bundleRequests, ['qalun-libya']);
  });
}
