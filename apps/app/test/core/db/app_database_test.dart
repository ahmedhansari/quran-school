import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/db/app_database.dart';
import 'package:quran_school_app/core/db/database_key_store.dart';
import 'package:quran_school_app/core/db/database_providers.dart';

class _InMemoryKeyStore extends DatabaseKeyStore {
  String? _stored;
  int readCount = 0;
  int writeCount = 0;
  int deleteCount = 0;

  @override
  Future<String?> readKey() async {
    readCount++;
    return _stored;
  }

  @override
  Future<void> writeKey(String key) async {
    writeCount++;
    _stored = key;
  }

  @override
  Future<void> deleteKey() async {
    deleteCount++;
    _stored = null;
  }
}

void main() {
  group('DatabaseKeyStore', () {
    test('generates and persists a 256-bit hex key when none exists', () async {
      final store = _InMemoryKeyStore();

      final key = await store.getOrCreateKey();

      expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(store.writeCount, 1);
      expect(await store.readKey(), key);
    });

    test('reuses existing key without overwriting it', () async {
      final store = _InMemoryKeyStore();
      final first = await store.getOrCreateKey();

      final second = await store.getOrCreateKey();

      expect(second, first);
      expect(store.writeCount, 1);
    });

    test('deleteKey removes stored key so a new key is generated next', () async {
      final store = _InMemoryKeyStore();
      final first = await store.getOrCreateKey();

      await store.deleteKey();
      final afterDelete = await store.getOrCreateKey();

      expect(store.deleteCount, 1);
      expect(afterDelete, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(afterDelete, isNot(first));
    });
  });

  group('SQLCipher setup', () {
    test('applies PRAGMA key with escaped single quotes', () {
      final commands = <String>[];

      buildSqlCipherSetup("ab'cd", execute: commands.add);

      expect(commands, hasLength(1));
      expect(commands.single, "PRAGMA key = 'ab''cd';");
    });

    test('rejects empty key', () {
      expect(
        () => buildSqlCipherSetup('   ', execute: (_) {}),
        throwsArgumentError,
      );
    });
  });

  group('Web local storage guard (kIsWeb)', () {
    test('openAppDatabase throws and never touches key store on web', () async {
      final store = _InMemoryKeyStore();
      var executorOpened = false;

      await expectLater(
        () => openAppDatabase(
          keyStore: store,
          isWeb: true,
          openExecutor: (key) {
            executorOpened = true;
            return NativeDatabase.memory();
          },
        ),
        throwsA(isA<LocalStorageDisabledOnWebException>()),
      );

      expect(store.readCount, 0);
      expect(store.writeCount, 0);
      expect(executorOpened, isFalse);
    });

    test('localDatabaseProvider returns null on web without reading keys', () async {
      final store = _InMemoryKeyStore();
      final container = ProviderContainer(
        overrides: [
          isWebProvider.overrideWithValue(true),
          databaseKeyStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);

      final db = await container.read(localDatabaseProvider.future);

      expect(db, isNull);
      expect(store.readCount, 0);
      expect(store.writeCount, 0);
    });
  });

  group('AppDatabase', () {
    test('supports open with key store on non-web and CRUD on local_meta_entries', () async {
      final store = _InMemoryKeyStore();
      String? receivedKey;

      final db = await openAppDatabase(
        keyStore: store,
        isWeb: false,
        openExecutor: (key) {
          receivedKey = key;
          return NativeDatabase.memory();
        },
      );
      addTearDown(db.close);

      expect(receivedKey, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(store.writeCount, 1);

      await db.setMetaValue('last_sync_cursor', 'cursor-1');
      expect(await db.getMetaValue('last_sync_cursor'), 'cursor-1');

      await db.setMetaValue('last_sync_cursor', 'cursor-2');
      expect(await db.getMetaValue('last_sync_cursor'), 'cursor-2');

      await db.deleteMetaValue('last_sync_cursor');
      expect(await db.getMetaValue('last_sync_cursor'), isNull);
    });
  });
}
