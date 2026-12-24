import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quran_school_app/app.dart';
import 'package:quran_school_app/core/sync/background_task.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await registerBackgroundSync();
  runApp(
    const ProviderScope(
      child: QuranSchoolApp(),
    ),
  );
}
