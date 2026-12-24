import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';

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
