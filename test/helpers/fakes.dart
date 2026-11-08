import 'dart:io';

import 'package:mobilevault/utils/crypto_service.dart';
import 'package:mobilevault/utils/secure_store.dart';
import 'package:mobilevault/utils/vault_storage.dart';

/// Argon2id parameters small enough for fast tests.
const KdfParams fastKdf = KdfParams(
  memoryKiB: 64,
  iterations: 1,
  parallelism: 1,
);

/// In-memory replacement for the Keychain / Keystore.
class InMemorySecureStore implements SecureStore {
  /// Stored values, visible to tests.
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<void> deleteAll() async => values.clear();
}

/// Creates vault storage in a fresh temp directory, deleted after the test.
Future<VaultStorage> tempStorage() async {
  final dir = await Directory.systemTemp.createTemp('mobilevault_test');
  addTearDownDir(dir);
  final storage = VaultStorage(Directory('${dir.path}/vault'));
  await storage.wipe();
  return storage;
}

final List<Directory> _dirs = [];

/// Remembers [dir] so [deleteTempDirs] removes it.
void addTearDownDir(Directory dir) => _dirs.add(dir);

/// Deletes all temp directories created by [tempStorage].
Future<void> deleteTempDirs() async {
  for (final dir in _dirs) {
    if (await dir.exists()) await dir.delete(recursive: true);
  }
  _dirs.clear();
}

/// Controllable clock for lockout tests.
class FakeClock {
  /// Starts at [now].
  FakeClock(this.now);

  /// Current time.
  DateTime now;

  /// Moves the clock forward.
  void advance(Duration d) => now = now.add(d);

  /// Returns [now]; pass as `clock: clock.call`.
  DateTime call() => now;
}
