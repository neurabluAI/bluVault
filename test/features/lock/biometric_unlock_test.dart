import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/biometric_unlock.dart';
import 'package:mobilevault/features/lock/data/key_repository.dart';
import 'package:mobilevault/features/lock/logic/lock_cubit.dart';
import 'package:mobilevault/features/lock/logic/lock_state.dart';
import 'package:mobilevault/features/settings/data/settings_repository.dart';
import 'package:mobilevault/utils/crypto_service.dart';
import 'package:mobilevault/utils/vault_storage.dart';

import '../../helpers/fakes.dart';

void main() {
  const pin = '482915';
  const texts = BiometricPromptTexts(title: 't', cancel: 'c');
  late InMemorySecureStore store;
  late VaultStorage storage;
  late FakeBiometricUnlock bio;
  late FakeClock clock;

  LockCubit newCubit() => LockCubit(
    keys: KeyRepository(
      store: store,
      crypto: CryptoService(),
      kdfParams: fastKdf,
    ),
    storage: storage,
    settings: SettingsRepository(store),
    biometrics: bio,
    clock: clock.call,
  );

  /// A vault with biometric unlock turned on, locked again.
  Future<LockCubit> lockedWithBiometrics() async {
    final cubit = newCubit();
    await cubit.init();
    await cubit.setUp(pin);
    expect(await cubit.setBiometricsEnabled(enabled: true), isTrue);
    await cubit.lock();
    return cubit;
  }

  setUp(() async {
    store = InMemorySecureStore();
    storage = await tempStorage();
    bio = FakeBiometricUnlock();
    clock = FakeClock(DateTime.utc(2026, 11, 8, 12));
  });
  tearDown(deleteTempDirs);

  test('off by default: no biometric option on the lock screen', () async {
    final cubit = newCubit();
    await cubit.init();
    await cubit.setUp(pin);
    await cubit.lock();
    expect((cubit.state as LockLocked).biometricKind, BiometricKind.none);
    expect((await cubit.biometricStatus()).enabled, isFalse);
  });

  test('turning it on offers it on the lock screen and unlocks', () async {
    final cubit = await lockedWithBiometrics();
    expect((cubit.state as LockLocked).biometricKind, BiometricKind.face);
    await cubit.unlockWithBiometrics(texts);
    expect(cubit.state, isA<LockUnlocked>());
    expect(bio.prompts, 1);
  });

  test('can only be turned on while unlocked', () async {
    final cubit = await lockedWithBiometrics();
    await cubit.setBiometricsEnabled(enabled: false); // locked: ignored
    expect(bio.storedVault, isNotNull);
  });

  test('not offered when the device has no biometrics', () async {
    final cubit = newCubit();
    await cubit.init();
    await cubit.setUp(pin);
    bio.kind = BiometricKind.none;
    expect(await cubit.setBiometricsEnabled(enabled: true), isFalse);
    expect(bio.storedVault, isNull);
  });

  test('cancelling stays locked and does not count as a wrong PIN', () async {
    final cubit = await lockedWithBiometrics();
    bio.nextResult = const BiometricCancelled();
    await cubit.unlockWithBiometrics(texts);
    final state = cubit.state as LockLocked;
    expect(state.failedAttempts, 0);
    expect(state.biometricKind, BiometricKind.face); // still offered
  });

  test('a biometric unlock resets the wrong-PIN counter', () async {
    final cubit = await lockedWithBiometrics();
    await cubit.unlock('000001');
    await cubit.unlock('000002');
    await cubit.unlockWithBiometrics(texts);
    await cubit.lock();
    expect((cubit.state as LockLocked).failedAttempts, 0);
  });

  test('changed biometrics turn it off and explain why', () async {
    final cubit = await lockedWithBiometrics();
    bio.nextResult = const BiometricInvalidated();
    await cubit.unlockWithBiometrics(texts);
    final state = cubit.state as LockLocked;
    expect(state.biometricInvalidated, isTrue);
    expect(state.biometricKind, BiometricKind.none);
    // The PIN still works.
    await cubit.unlock(pin);
    expect(cubit.state, isA<LockUnlocked>());
  });

  test('a wrong key from biometric storage never opens the vault', () async {
    final cubit = await lockedWithBiometrics();
    bio.storedKey = CryptoService().newKey(); // e.g. corrupted keychain
    await cubit.unlockWithBiometrics(texts);
    expect(cubit.state, isA<LockLocked>());
    expect((cubit.state as LockLocked).biometricInvalidated, isTrue);
    expect(bio.storedVault, isNull);
  });

  test('deleting the vault removes the biometric key', () async {
    final cubit = await lockedWithBiometrics();
    await cubit.unlock(pin);
    await cubit.wipe();
    expect(bio.storedVault, isNull);
    expect(bio.storedKey, isNull);
  });

  test('a reinstall (keys without files) removes the biometric key', () async {
    final cubit = await lockedWithBiometrics();
    await cubit.close();
    await storage.wipe();
    await newCubit().init();
    expect(bio.storedKey, isNull);
  });

  test('older vaults get the key check on their next PIN unlock', () async {
    final cubit = newCubit();
    await cubit.init();
    await cubit.setUp(pin);
    await cubit.lock();
    store.values.remove('vault.keyCheck'); // vault from before this feature
    final keys = KeyRepository(
      store: store,
      crypto: CryptoService(),
      kdfParams: fastKdf,
    );
    expect(await keys.isMasterKey(Uint8List(32)), isFalse);
    await cubit.unlock(pin);
    expect(store.values['vault.keyCheck'], isNotNull);
  });
}
