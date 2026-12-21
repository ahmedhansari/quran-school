import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app_database.dart' show buildSqlCipherSetup;

QueryExecutor openEncryptedPlatformExecutor(
  String encryptionKey, {
  required String databaseFileName,
}) {
  return LazyDatabase(() async {
    final supportDir = await getApplicationSupportDirectory();
    final dbFile = File(p.join(supportDir.path, databaseFileName));
    if (!dbFile.parent.existsSync()) {
      dbFile.parent.createSync(recursive: true);
    }
    return NativeDatabase.createInBackground(
      dbFile,
      setup: (rawDb) {
        final cipherVersion = rawDb.select('PRAGMA cipher_version;');
        if (cipherVersion.isEmpty) {
          throw StateError(
            'SQLCipher is not active; refusing to open an unencrypted local database.',
          );
        }
        buildSqlCipherSetup(encryptionKey, execute: rawDb.execute);
      },
    );
  });
}
