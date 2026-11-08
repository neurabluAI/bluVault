import 'dart:io';
import 'dart:typed_data';

import 'package:mobilevault/features/lock/data/biometric_unlock.dart';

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

/// Controllable stand-in for Face ID / fingerprint.
class FakeBiometricUnlock implements BiometricUnlock {
  /// What the device offers.
  BiometricKind kind = BiometricKind.face;

  /// What the next prompt does: `null` = succeed with the stored key.
  BiometricResult? nextResult;

  /// Vault and key stored by [enable].
  String? storedVault;

  /// Stored key.
  Uint8List? storedKey;

  /// Number of prompts shown.
  int prompts = 0;

  @override
  Future<BiometricKind> availableKind() async => kind;

  @override
  Future<bool> isEnabled(String vaultId) async => storedVault == vaultId;

  @override
  Future<void> enable(String vaultId, Uint8List masterKey) async {
    storedVault = vaultId;
    storedKey = Uint8List.fromList(masterKey);
  }

  @override
  Future<void> disable() async {
    storedVault = null;
    storedKey = null;
  }

  @override
  Future<BiometricResult> unlock(
    String vaultId,
    BiometricPromptTexts texts,
  ) async {
    prompts++;
    final result = nextResult;
    if (result != null) return result;
    if (storedVault != vaultId || storedKey == null) {
      return const BiometricInvalidated();
    }
    return BiometricSuccess(Uint8List.fromList(storedKey!));
  }
}
