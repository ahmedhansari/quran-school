import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:quran_school_app/core/db/app_database.dart';

import '../../core/progress/mushaf_fixture.dart';

AppDatabase memoryDb() => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

/// One halaqa, two students: أحمد has a 5-ayah forward plan, سالم has none.
Future<void> seed(AppDatabase db) async {
  await db
      .into(db.halaqat)
      .insert(HalaqatCompanion.insert(id: 'h-1', name: 'حلقة الفجر'));
  for (final (id, name) in [('s-1', 'أحمد'), ('s-2', 'سالم')]) {
    await db
        .into(db.students)
        .insert(
          StudentsCompanion.insert(
            id: id,
            globalStudentId: 'g-$id',
            fullName: name,
            gender: 'm',
            status: 'active',
          ),
        );
    await db
        .into(db.enrollments)
        .insert(
          EnrollmentsCompanion.insert(
            id: 'e-$id',
            studentId: id,
            halaqaId: 'h-1',
            fromDate: '2026-01-01',
          ),
        );
  }
  await db
      .into(db.plans)
      .insert(
        PlansCompanion.insert(
          studentId: 's-1',
          direction: 'forward',
          startSurah: 2,
          startAyah: 1,
          dailyNewAyahs: const Value(5),
          minorReviewPages: const Value(2),
          majorReviewJuz: const Value(1),
        ),
      );
  await db.setSyncValue('mushaf_edition_id', 'ed-1');
  await db.setSyncValue('mushaf_bundle', jsonEncode(bundleOf('qalun-libya')));
}
