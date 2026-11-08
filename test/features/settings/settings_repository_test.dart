import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/settings/data/settings_repository.dart';

import '../../helpers/fakes.dart';

void main() {
  test('defaults: 5 minutes, wipe off', () async {
    final repo = SettingsRepository(InMemorySecureStore());
    expect(await repo.autoLockTimeout(), const Duration(minutes: 5));
    expect(await repo.wipeOnFailures(), isFalse);
  });

  test('stores changes', () async {
    final repo = SettingsRepository(InMemorySecureStore());
    await repo.setAutoLockTimeout(const Duration(minutes: 15));
    await repo.setWipeOnFailures(enabled: true);
    expect(await repo.autoLockTimeout(), const Duration(minutes: 15));
    expect(await repo.wipeOnFailures(), isTrue);
  });

  test('an unknown stored timeout falls back to the default', () async {
    final store = InMemorySecureStore()
      ..values['settings.autoLockMinutes'] = '7';
    expect(
      await SettingsRepository(store).autoLockTimeout(),
      const Duration(minutes: 5),
    );
  });
}
