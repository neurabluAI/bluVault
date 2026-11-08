import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/logic/pin_rules.dart';

void main() {
  test('accepts a normal 6-digit PIN', () {
    expect(PinRules.isWellFormed('482915'), isTrue);
    expect(PinRules.isTooSimple('482915'), isFalse);
  });

  test('rejects wrong length and non-digits', () {
    expect(PinRules.isWellFormed('12345'), isFalse);
    expect(PinRules.isWellFormed('1234567'), isFalse);
    expect(PinRules.isWellFormed('12a456'), isFalse);
    expect(PinRules.isTooSimple('12a456'), isTrue);
  });

  test('rejects repeated digits and straight runs', () {
    for (final pin in [
      '000000',
      '111111',
      '123456',
      '345678',
      '987654',
      '654321',
    ]) {
      expect(PinRules.isTooSimple(pin), isTrue, reason: pin);
    }
  });
}
