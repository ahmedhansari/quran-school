import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quran_school_app/app.dart';

void main() {
  runApp(
    const ProviderScope(
      child: QuranSchoolApp(),
    ),
  );
}
