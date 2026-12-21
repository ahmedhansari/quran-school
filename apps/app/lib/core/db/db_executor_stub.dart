import 'package:drift/drift.dart';

import 'app_database.dart' show LocalStorageDisabledOnWebException;

QueryExecutor openEncryptedPlatformExecutor(
  String encryptionKey, {
  required String databaseFileName,
}) {
  throw const LocalStorageDisabledOnWebException();
}
