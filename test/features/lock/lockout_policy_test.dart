import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/logic/lockout_policy.dart';

void main() {
  test('first three wrong PINs have no delay', () {
    for (var i = 0; i <= 3; i++) {
      expect(LockoutPolicy.delayAfter(i), isNull);
    }
  });

  test('delay starts at 30 s and doubles', () {
    expect(LockoutPolicy.delayAfter(4), const Duration(seconds: 30));
    expect(LockoutPolicy.delayAfter(5), const Duration(minutes: 1));
    expect(LockoutPolicy.delayAfter(6), const Duration(minutes: 2));
  });

  test('delay is capped at one hour', () {
    expect(LockoutPolicy.delayAfter(12), LockoutPolicy.maxDelay);
    expect(LockoutPolicy.delayAfter(1000), LockoutPolicy.maxDelay);
  });
}
