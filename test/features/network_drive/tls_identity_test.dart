import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/network_drive/data/tls_identity.dart';

import '../../helpers/fakes.dart';

void main() {
  test('creates the identity once and keeps it', () async {
    final store = InMemorySecureStore();
    final first = await TlsIdentityStore(store).loadOrCreate();
    final second = await TlsIdentityStore(store).loadOrCreate();
    expect(first.certificatePem, contains('BEGIN CERTIFICATE'));
    expect(second.fingerprint, first.fingerprint);
    expect(
      first.fingerprint,
      matches(RegExp(r'^([0-9A-F]{2}:){31}[0-9A-F]{2}$')),
    );
    // Usable by dart:io's TLS stack.
    first.toSecurityContext();
  }, timeout: const Timeout(Duration(minutes: 2)));
}
