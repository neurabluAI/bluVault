import 'dart:math';

/// One-time login for a sharing session.
class DriveCredentials {
  /// Creates credentials.
  const DriveCredentials({required this.username, required this.password});

  /// Creates fresh random credentials. The password uses characters that
  /// are easy to read and type ("k7m2-p9qx-4tdw").
  factory DriveCredentials.random({Random? random}) {
    final rng = random ?? Random.secure();
    const alphabet = 'abcdefghjkmnpqrstuvwxyz23456789';
    String group() =>
        List.generate(4, (_) => alphabet[rng.nextInt(alphabet.length)]).join();
    return DriveCredentials(
      username: 'vault',
      password: '${group()}-${group()}-${group()}',
    );
  }

  /// User name to enter in Finder.
  final String username;

  /// Password to enter in Finder.
  final String password;
}
