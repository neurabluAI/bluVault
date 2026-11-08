/// Rules for slowing down PIN guessing.
abstract final class LockoutPolicy {
  /// Wrong PINs allowed before a delay starts.
  static const int freeAttempts = 3;

  /// Wrong PINs after which the vault is deleted, if that setting is on.
  static const int wipeAfterAttempts = 10;

  /// Longest delay between attempts.
  static const Duration maxDelay = Duration(hours: 1);

  /// Returns how long the user must wait after [failedAttempts] wrong PINs,
  /// or `null` if they can try again right away.
  ///
  /// 1–3 wrong PINs: no delay; 4th: 30 s; then doubling up to [maxDelay].
  static Duration? delayAfter(int failedAttempts) {
    if (failedAttempts <= freeAttempts) return null;
    final exponent = failedAttempts - freeAttempts - 1;
    if (exponent >= 7) return maxDelay;
    final delay = Duration(seconds: 30 * (1 << exponent));
    return delay > maxDelay ? maxDelay : delay;
  }
}
