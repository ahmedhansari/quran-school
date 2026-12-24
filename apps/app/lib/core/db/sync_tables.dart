import 'package:drift/drift.dart';

/// Local copy of the data a teacher needs without a connection (specs/002 data-model).
class Halaqat extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// JSON: `[{day, slot, start_time}]`, the sessions of the week.
  TextColumn get schedule => text().withDefault(const Constant('[]'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Students extends Table {
  TextColumn get id => text()();
  TextColumn get globalStudentId => text()();
  TextColumn get fullName => text()();
  TextColumn get gender => text()();
  TextColumn get birthDate => text().nullable()();
  TextColumn get status => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Enrollments extends Table {
  TextColumn get id => text()();
  TextColumn get studentId => text()();
  TextColumn get halaqaId => text()();
  TextColumn get fromDate => text()();
  TextColumn get toDate => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Plans extends Table {
  TextColumn get studentId => text()();
  TextColumn get direction => text()();
  IntColumn get startSurah => integer()();
  IntColumn get startAyah => integer()();
  RealColumn get dailyNewAyahs => real().nullable()();
  RealColumn get dailyNewLines => real().nullable()();
  RealColumn get dailyNewThumns => real().nullable()();
  RealColumn get minorReviewPages => real().nullable()();
  RealColumn get majorReviewJuz => real().nullable()();
  RealColumn get majorReviewThumns => real().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {studentId};
}

/// Append-only: rows are inserted once and never edited. A correction is a new row.
class RecitationEvents extends Table {
  TextColumn get id => text()();
  TextColumn get studentId => text()();
  TextColumn get halaqaId => text()();
  TextColumn get teacherMembershipId => text().nullable()();
  TextColumn get type => text()();
  TextColumn get correctsEventId => text().nullable()();
  TextColumn get mushafEditionId => text()();
  IntColumn get sessionSlot => integer().nullable()();
  IntColumn get fromSurah => integer()();
  IntColumn get fromAyah => integer()();
  IntColumn get toSurah => integer()();
  IntColumn get toAyah => integer()();
  IntColumn get grade => integer()();
  TextColumn get errorTags => text().withDefault(const Constant('[]'))();
  TextColumn get note => text().nullable()();
  TextColumn get recordedAt => text()();
  TextColumn get receivedAt => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Append-only, like [RecitationEvents].
class AttendanceEvents extends Table {
  TextColumn get id => text()();
  TextColumn get studentId => text()();
  TextColumn get halaqaId => text()();
  TextColumn get sessionDate => text()();
  IntColumn get sessionSlot => integer()();
  TextColumn get status => text()();
  TextColumn get recordedAt => text()();
  TextColumn get receivedAt => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class FeatureFlags extends Table {
  TextColumn get feature => text()();
  BoolColumn get enabled => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {feature};
}

/// Events not yet confirmed by the server, in the order they were recorded.
class Outbox extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text().unique()();
  TextColumn get payload => text()();
  IntColumn get createdAtMs => integer()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
}

@DataClassName('SyncStateEntry')
class SyncStateEntries extends Table {
  @override
  String get tableName => 'sync_state';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Exam results entered without a connection (spec 003, module 1). They keep the id made on the device, so a retry is a no-op for the server.
class PendingExamResults extends Table {
  TextColumn get id => text()();
  TextColumn get payload => text()();
  TextColumn get createdAt => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
