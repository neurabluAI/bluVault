import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/key_repository.dart';
import 'package:mobilevault/features/lock/logic/lock_cubit.dart';
import 'package:mobilevault/features/lock/logic/lock_state.dart';
import 'package:mobilevault/features/settings/data/settings_repository.dart';
import 'package:mobilevault/utils/crypto_service.dart';
import 'package:mobilevault/utils/vault_storage.dart';

import '../../helpers/fakes.dart';

void main() {
  const pin = '482915';
  late InMemorySecureStore store;
  late VaultStorage storage;
  late SettingsRepository settings;
  late FakeClock clock;

  LockCubit newCubit() => LockCubit(
    keys: KeyRepository(
      store: store,
      crypto: CryptoService(),
      kdfParams: fastKdf,
    ),
    storage: storage,
    settings: settings,
    clock: clock.call,
  );

  Future<LockCubit> lockedVault() async {
    final setup = newCubit();
    await setup.init();
    await setup.setUp(pin);
    await setup.close();
    final cubit = newCubit();
    await cubit.init();
    return cubit;
  }

  setUp(() async {
    store = InMemorySecureStore();
    storage = await tempStorage();
    settings = SettingsRepository(store);
    clock = FakeClock(DateTime.utc(2026, 11, 8, 12));
  });
  tearDown(deleteTempDirs);

  test('fresh install requires setup', () async {
    final cubit = newCubit();
    await cubit.init();
    expect(cubit.state, const LockSetupRequired());
  });

  test('setUp creates the vault and unlocks it', () async {
    final cubit = newCubit();
    await cubit.init();
    await cubit.setUp(pin);
    expect(cubit.state, isA<LockUnlocked>());
    expect(await storage.readVaultId(), isNotNull);
  });

  test('setUp rejects a too simple PIN', () async {
    final cubit = newCubit();
    await cubit.init();
    expect(() => cubit.setUp('123456'), throwsArgumentError);
  });

  test('restart with an existing vault shows the lock screen', () async {
    final cubit = await lockedVault();
    expect(cubit.state, isA<LockLocked>());
  });

  test('leftover keychain items without vault files are reset', () async {
    final cubit = await lockedVault();
    await cubit.close();
    await storage.wipe(); // e.g. app reinstalled on iOS
    final fresh = newCubit();
    await fresh.init();
    expect(fresh.state, const LockSetupRequired());
    expect(store.values, isEmpty);
  });

  test('correct PIN unlocks and resets the failure counter', () async {
    final cubit = await lockedVault();
    await cubit.unlock('000001');
    await cubit.unlock(pin);
    expect(cubit.state, isA<LockUnlocked>());
    await cubit.lock();
    expect((cubit.state as LockLocked).failedAttempts, 0);
  });

  test('wrong PIN stays locked and counts the attempt', () async {
    final cubit = await lockedVault();
    await cubit.unlock('000001');
    final state = cubit.state as LockLocked;
    expect(state.failedAttempts, 1);
    expect(state.lastAttemptFailed, isTrue);
    expect(state.lockedUntil, isNull);
  });

  test(
    '4th wrong PIN starts a 30 s lockout that blocks even the right PIN',
    () async {
      final cubit = await lockedVault();
      for (var i = 0; i < 4; i++) {
        await cubit.unlock('000001');
      }
      final state = cubit.state as LockLocked;
      expect(state.lockedUntil, clock.now.add(const Duration(seconds: 30)));

      await cubit.unlock(pin);
      expect(cubit.state, isA<LockLocked>());

      clock.advance(const Duration(seconds: 31));
      await cubit.unlock(pin);
      expect(cubit.state, isA<LockUnlocked>());
    },
  );

  test('failure count and lockout survive an app restart', () async {
    final cubit = await lockedVault();
    for (var i = 0; i < 4; i++) {
      await cubit.unlock('000001');
    }
    await cubit.close();
    final restarted = newCubit();
    await restarted.init();
    final state = restarted.state as LockLocked;
    expect(state.failedAttempts, 4);
    expect(state.lockedUntil, isNotNull);
  });

  test('without the wipe setting, 10 wrong PINs keep the vault', () async {
    final cubit = await lockedVault();
    for (var i = 0; i < 10; i++) {
      await cubit.unlock('000001');
      clock.advance(const Duration(hours: 2));
    }
    expect(cubit.state, isA<LockLocked>());
    expect((cubit.state as LockLocked).attemptsBeforeWipe, isNull);
    expect(await storage.readVaultId(), isNotNull);
  });

  test('with the wipe setting, the 10th wrong PIN deletes the vault', () async {
    final cubit = await lockedVault();
    await settings.setWipeOnFailures(enabled: true);
    for (var i = 0; i < 9; i++) {
      await cubit.unlock('000001');
      clock.advance(const Duration(hours: 2));
    }
    expect((cubit.state as LockLocked).attemptsBeforeWipe, 1);
    await cubit.unlock('000001');
    expect(cubit.state, const LockSetupRequired(wipedAfterFailures: true));
    expect(await storage.readVaultId(), isNull);
    expect(store.values, isEmpty);
  });

  test('lock destroys the session key', () async {
    final cubit = newCubit();
    await cubit.init();
    await cubit.setUp(pin);
    final session = (cubit.state as LockUnlocked).session;
    await cubit.lock();
    expect(session.isActive, isFalse);
    expect(cubit.state, isA<LockLocked>());
  });

  test('wipe deletes the vault and requires setup', () async {
    final cubit = newCubit();
    await cubit.init();
    await cubit.setUp(pin);
    await cubit.wipe();
    expect(cubit.state, const LockSetupRequired());
    expect(store.values, isEmpty);
  });
}
