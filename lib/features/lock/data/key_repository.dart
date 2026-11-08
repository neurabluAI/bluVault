import 'dart:convert';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../../utils/crypto_service.dart';
import '../../../utils/secure_store.dart';

/// Persisted brute-force protection state.
class LockoutRecord {
  /// Creates a record.
  const LockoutRecord({required this.failedAttempts, this.lockedUntil});

  /// Consecutive wrong PINs since the last successful unlock.
  final int failedAttempts;

  /// No unlock attempt is accepted before this time.
  final DateTime? lockedUntil;
}

/// Creates the vault master key and keeps it wrapped with a key derived
/// from the user's PIN.
///
/// ```
/// PIN ──Argon2id(salt)──► KEK ──AES-GCM──► wrapped master key (Keychain)
/// ```
/// Neither the PIN nor the KEK is ever stored.
class KeyRepository {
  /// Creates the repository. [kdfParams] is used for new vaults only;
  /// existing vaults keep the parameters they were created with.
  KeyRepository({
    required this._store,
    required this._crypto,
    this._kdfParams = KdfParams.standard,
    this._uuid = const Uuid(),
  });

  final SecureStore _store;
  final CryptoService _crypto;
  final KdfParams _kdfParams;
  final Uuid _uuid;

  static const String _kVaultId = 'vault.id';
  static const String _kSalt = 'vault.salt';
  static const String _kKdf = 'vault.kdf';
  static const String _kWrappedKey = 'vault.wrappedKey';
  static const String _kKeyCheck = 'vault.keyCheck';
  static const String _keyCheckText = 'bluvault-key-check-v1';
  static const String _kFailed = 'lock.failedAttempts';
  static const String _kLockedUntil = 'lock.lockedUntil';

  /// Returns the id of the vault set up on this device, or `null`.
  Future<String?> vaultId() => _store.read(_kVaultId);

  /// Whether a vault has been set up.
  Future<bool> hasVault() async =>
      await _store.read(_kWrappedKey) != null && await vaultId() != null;

  /// Creates a new vault protected by [pin] and returns its id and master
  /// key. The caller owns the returned key.
  Future<({String vaultId, Uint8List masterKey})> createVault(
    String pin,
  ) async {
    final id = _uuid.v4();
    final masterKey = _crypto.newKey();
    final salt = _crypto.randomBytes(16);
    final kek = await _crypto.deriveKeyFromPin(pin, salt, _kdfParams);
    try {
      final wrapped = await _crypto.seal(kek, masterKey, aad: utf8.encode(id));
      await _store.write(_kSalt, base64Encode(salt));
      await _store.write(_kKdf, jsonEncode(_kdfParams.toJson()));
      await _store.write(_kWrappedKey, jsonEncode(wrapped.toJson()));
      await _store.write(_kVaultId, id);
      await ensureKeyCheck(masterKey);
    } finally {
      CryptoService.wipe(kek);
    }
    return (vaultId: id, masterKey: masterKey);
  }

  /// Returns the master key if [pin] is correct, otherwise `null`.
  Future<Uint8List?> unlock(String pin) async {
    final id = await vaultId();
    final saltText = await _store.read(_kSalt);
    final kdfText = await _store.read(_kKdf);
    final wrappedText = await _store.read(_kWrappedKey);
    if (id == null || saltText == null || kdfText == null) return null;
    if (wrappedText == null) return null;

    final params = KdfParams.fromJson(
      jsonDecode(kdfText) as Map<String, dynamic>,
    );
    final kek = await _crypto.deriveKeyFromPin(
      pin,
      base64Decode(saltText),
      params,
    );
    try {
      final wrapped = SealedBox.fromJson(
        jsonDecode(wrappedText) as Map<String, dynamic>,
      );
      return await _crypto.open(kek, wrapped, aad: utf8.encode(id));
    } on CryptoFailure {
      return null;
    } finally {
      CryptoService.wipe(kek);
    }
  }

  /// Stores a value encrypted with [masterKey], so a key from somewhere
  /// else (biometric storage) can be checked before it's used. Vaults
  /// created before this existed get it on their next PIN unlock.
  Future<void> ensureKeyCheck(Uint8List masterKey) async {
    if (await _store.read(_kKeyCheck) != null) return;
    final id = await vaultId();
    if (id == null) return;
    final box = await _crypto.seal(
      masterKey,
      utf8.encode(_keyCheckText),
      aad: utf8.encode(id),
    );
    await _store.write(_kKeyCheck, jsonEncode(box.toJson()));
  }

  /// Whether [masterKey] is the key of this vault. Without a stored check
  /// (old vault, never unlocked by PIN since) this can't be known: `false`.
  Future<bool> isMasterKey(Uint8List masterKey) async {
    final id = await vaultId();
    final text = await _store.read(_kKeyCheck);
    if (id == null || text == null) return false;
    try {
      final clear = await _crypto.open(
        masterKey,
        SealedBox.fromJson(jsonDecode(text) as Map<String, dynamic>),
        aad: utf8.encode(id),
      );
      return utf8.decode(clear) == _keyCheckText;
    } on CryptoFailure {
      return false;
    }
  }

  /// Reads the brute-force protection state.
  Future<LockoutRecord> readLockout() async {
    final failed = int.tryParse(await _store.read(_kFailed) ?? '') ?? 0;
    final untilMs = int.tryParse(await _store.read(_kLockedUntil) ?? '');
    return LockoutRecord(
      failedAttempts: failed,
      lockedUntil: untilMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(untilMs, isUtc: true),
    );
  }

  /// Persists the brute-force protection state.
  Future<void> writeLockout(LockoutRecord record) async {
    await _store.write(_kFailed, '${record.failedAttempts}');
    final until = record.lockedUntil;
    if (until == null) {
      await _store.delete(_kLockedUntil);
    } else {
      await _store.write(
        _kLockedUntil,
        '${until.toUtc().millisecondsSinceEpoch}',
      );
    }
  }

  /// Deletes all key material and lockout state.
  Future<void> wipe() => _store.deleteAll();
}
