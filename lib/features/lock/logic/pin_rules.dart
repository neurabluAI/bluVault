/// Validation rules for a new PIN.
abstract final class PinRules {
  /// Number of digits in a PIN.
  static const int length = 6;

  static final RegExp _digits = RegExp(r'^\d+$');

  /// Whether [pin] has the right length and contains digits only.
  static bool isWellFormed(String pin) =>
      pin.length == length && _digits.hasMatch(pin);

  /// Whether [pin] is too easy to guess: all the same digit (111111) or a
  /// straight ascending or descending run (123456, 987654).
  static bool isTooSimple(String pin) {
    if (!isWellFormed(pin)) return true;
    final digits = pin.codeUnits;
    bool allSteps(int step) {
      for (var i = 1; i < digits.length; i++) {
        if (digits[i] - digits[i - 1] != step) return false;
      }
      return true;
    }

    return allSteps(0) || allSteps(1) || allSteps(-1);
  }
}
