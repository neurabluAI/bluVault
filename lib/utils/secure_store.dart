import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small key-value store for secrets (wrapped keys, lockout state, settings).
abstract interface class SecureStore {
  /// Returns the value for [key], or `null` if it doesn't exist.
  Future<String?> read(String key);

  /// Stores [value] under [key].
  Future<void> write(String key, String value);

  /// Removes [key].
  Future<void> delete(String key);

  /// Removes every value written by the app.
  Future<void> deleteAll();
}

/// [SecureStore] backed by the iOS Keychain and the Android Keystore.
///
/// Keychain items are `ThisDeviceOnly`, so they are never included in
/// iCloud backups or migrated to another device.
class KeychainSecureStore implements SecureStore {
  /// Creates the store with the app's hardened storage options.
  const KeychainSecureStore();

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
      synchronizable: false,
    ),
    aOptions: AndroidOptions(),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<void> deleteAll() => _storage.deleteAll();
}
