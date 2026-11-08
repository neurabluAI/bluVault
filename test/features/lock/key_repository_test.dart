import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/key_repository.dart';
import 'package:mobilevault/utils/crypto_service.dart';

import '../../helpers/fakes.dart';

void main() {
  late InMemorySecureStore store;
  late KeyRepository keys;

  setUp(() {
    store = InMemorySecureStore();
    keys = KeyRepository(
      store: store,
      crypto: CryptoService(),
      kdfParams: fastKdf,
    );
  });

  test(
    'createVault stores a wrapped key, never the PIN or the raw key',
    () async {
      final created = await keys.createVault('482915');
      expect(await keys.hasVault(), isTrue);
      expect(await keys.vaultId(), created.vaultId);
      final everything = store.values.values.join();
      expect(everything, isNot(contains('482915')));
      expect(created.masterKey.length, 32);
    },
  );

  test('correct PIN returns the same master key', () async {
    final created = await keys.createVault('482915');
    expect(await keys.unlock('482915'), equals(created.masterKey));
  });

  test('wrong PIN returns null', () async {
    await keys.createVault('482915');
    expect(await keys.unlock('482916'), isNull);
  });

  test('unlock without a vault returns null', () async {
    expect(await keys.unlock('482915'), isNull);
  });

  test('lockout state round-trips', () async {
    final until = DateTime.utc(2030, 1, 1, 12);
    await keys.writeLockout(
      LockoutRecord(failedAttempts: 4, lockedUntil: until),
    );
    final read = await keys.readLockout();
    expect(read.failedAttempts, 4);
    expect(read.lockedUntil, until);
    await keys.writeLockout(const LockoutRecord(failedAttempts: 0));
    expect((await keys.readLockout()).lockedUntil, isNull);
  });

  test('wipe removes all key material', () async {
    await keys.createVault('482915');
    await keys.wipe();
    expect(await keys.hasVault(), isFalse);
    expect(store.values, isEmpty);
  });
}
