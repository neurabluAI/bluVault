import '../../../utils/secure_store.dart';

/// Stores user settings. They live in the secure store too, so deleting the
/// vault also resets them.
class SettingsRepository {
  /// Creates the repository.
  const SettingsRepository(this._store);

  final SecureStore _store;

  static const String _kAutoLockMinutes = 'settings.autoLockMinutes';
  static const String _kWipeOnFailures = 'settings.wipeOnFailures';
  static const String _kDriveWarningSeen = 'settings.driveWarningSeen';

  /// Inactivity timeouts the user can choose from, in minutes.
  static const List<int> autoLockChoices = [1, 5, 15];

  /// Default inactivity timeout, in minutes.
  static const int defaultAutoLockMinutes = 5;

  /// Returns the inactivity timeout.
  Future<Duration> autoLockTimeout() async {
    final minutes = int.tryParse(await _store.read(_kAutoLockMinutes) ?? '');
    return Duration(
      minutes: autoLockChoices.contains(minutes)
          ? minutes!
          : defaultAutoLockMinutes,
    );
  }

  /// Stores the inactivity timeout.
  Future<void> setAutoLockTimeout(Duration timeout) =>
      _store.write(_kAutoLockMinutes, '${timeout.inMinutes}');

  /// Whether the vault is deleted after too many wrong PINs. Off by default.
  Future<bool> wipeOnFailures() async =>
      await _store.read(_kWipeOnFailures) == 'true';

  /// Turns deleting the vault after too many wrong PINs on or off.
  Future<void> setWipeOnFailures({required bool enabled}) =>
      _store.write(_kWipeOnFailures, '$enabled');

  /// Whether the network drive privacy explanation was shown already.
  Future<bool> driveWarningSeen() async =>
      await _store.read(_kDriveWarningSeen) == 'true';

  /// Remembers that the network drive privacy explanation was shown.
  Future<void> setDriveWarningSeen() =>
      _store.write(_kDriveWarningSeen, 'true');
}
