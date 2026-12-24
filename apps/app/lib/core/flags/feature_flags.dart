import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../db/app_database.dart';
import '../db/database_providers.dart';

/// Switches of the active school (`GET /me/features`). Every non-core module is OFF until the
/// platform admin switches it on; a feature the app has never heard of is off too.
/// Offline, the last answer kept in the local database is used.
final featureFlagsProvider = FutureProvider<Map<String, bool>>((ref) async {
  final school = ref.watch(activeSchoolIdProvider);
  if (school == null) return const {};
  final db = await ref.watch(localDatabaseProvider.future);
  try {
    final res = await ref.watch(apiClientProvider).get<Map<String, dynamic>>('/me/features');
    final mine = ((res.data?[school] as Map?) ?? const {}).cast<String, bool>();
    if (db != null) await _remember(db, mine);
    return mine;
  } on Object {
    return db == null ? const {} : await _remembered(db);
  }
});

Future<void> _remember(AppDatabase db, Map<String, bool> flags) => db.transaction(() async {
      await db.delete(db.featureFlags).go();
      await db.batch((b) => b.insertAll(db.featureFlags, [
            for (final f in flags.entries) FeatureFlagsCompanion.insert(feature: f.key, enabled: f.value),
          ]));
    });

Future<Map<String, bool>> _remembered(AppDatabase db) async => {for (final r in await db.select(db.featureFlags).get()) r.feature: r.enabled};

/// Whether [feature] is on for the active school. Off while loading or when unknown.
final featureEnabledProvider = Provider.family<bool, String>((ref, feature) => ref.watch(featureFlagsProvider).value?[feature] ?? false);

/// Known non-core features (the same keys as the server's `@RequireFeature`).
abstract final class Features {
  static const dailyRecord = 'daily_record_v1';
  static const guardianPortal = 'guardian_portal';
}

// Per-school answers for the optional modules (spec 003), read for any school the person belongs to.

/// The features this school has switched on. Anything not listed is off, and so is everything when the answer
/// cannot be read: a module never appears by accident (constitution, rule 6).
final enabledFeaturesProvider = FutureProvider.autoDispose.family<Set<String>, String>(
  (ref, schoolId) async {
    final data = (await ref.watch(apiClientProvider).get<Object?>('/me/features')).data;
    final mine = data is Map ? data[schoolId] : null;
    return {
      if (mine is Map)
        for (final e in mine.entries)
          if (e.value == true) e.key as String,
    };
  },
  retry: (_, _) => null,
);

/// Whether one feature is on for the signed-in school.
bool featureOn(AsyncValue<Set<String>> features, String name) => features.value?.contains(name) ?? false;
