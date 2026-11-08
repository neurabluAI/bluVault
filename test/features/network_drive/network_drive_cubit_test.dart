import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/vault_session.dart';
import 'package:mobilevault/features/network_drive/data/tls_identity.dart';
import 'package:mobilevault/features/network_drive/logic/network_drive_cubit.dart';
import 'package:mobilevault/features/network_drive/webdav/vault_drive.dart';
import 'package:mobilevault/features/vault/data/vault_repository.dart';
import 'package:mobilevault/features/vault/logic/vault_cubit.dart';
import 'package:mobilevault/utils/crypto_service.dart';

import '../../helpers/fakes.dart';

void main() {
  late VaultCubit vault;
  late InMemorySecureStore store;

  setUp(() async {
    final crypto = CryptoService();
    vault = VaultCubit(
      VaultRepository(
        session: VaultSession(crypto.newKey()),
        storage: await tempStorage(),
        crypto: crypto,
      ),
    );
    await vault.load();
    store = InMemorySecureStore();
  });
  tearDown(deleteTempDirs);

  NetworkDriveCubit newCubit({InternetAddress? address}) => NetworkDriveCubit(
    vault: vault,
    identities: TlsIdentityStore(store),
    findAddress: () async => address,
    preferredPort: 0,
  );

  Future<int> propfind(DriveSharing s, String password) async {
    final client = HttpClient()..badCertificateCallback = (_, _, _) => true;
    try {
      final request = await client.openUrl('PROPFIND', Uri.parse('${s.url}/'));
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Basic ${base64Encode(utf8.encode('vault:$password'))}',
      );
      final response = await request.close();
      await response.drain<void>();
      return response.statusCode;
    } finally {
      client.close(force: true);
    }
  }

  test('without Wi-Fi sharing does not start', () async {
    final cubit = newCubit();
    await cubit.start();
    expect(cubit.state, const DriveOff(reason: DriveStopReason.noWifi));
  });

  test('start shares read-only with fresh credentials', () async {
    final cubit = newCubit(address: InternetAddress.loopbackIPv4);
    await cubit.start();
    final state = cubit.state as DriveSharing;
    expect(state.url, startsWith('https://127.0.0.1:'));
    expect(state.readOnly, isTrue);
    expect(state.fingerprint, hasLength(95));
    expect(await propfind(state, state.credentials.password), 207);
    await cubit.close();
  });

  test('guessing passwords blocks the device, sharing continues', () async {
    final cubit = newCubit(address: InternetAddress.loopbackIPv4);
    await cubit.start();
    var state = cubit.state as DriveSharing;
    for (var i = 0; i < 10; i++) {
      await propfind(state, 'wrong$i');
    }
    state = cubit.state as DriveSharing;
    expect(state.blocked, const [
      BlockedClient(address: '127.0.0.1', guessedPasswords: true),
    ]);
    expect(await propfind(state, state.credentials.password), 403);

    cubit.unblockClient('127.0.0.1');
    state = cubit.state as DriveSharing;
    expect(state.blocked, isEmpty);
    expect(await propfind(state, state.credentials.password), 207);
    await cubit.close();
  });

  test('a device blocked by the user can be allowed again', () async {
    final cubit = newCubit(address: InternetAddress.loopbackIPv4);
    await cubit.start();
    cubit.blockClient('127.0.0.1');
    var state = cubit.state as DriveSharing;
    expect(state.blocked.single.guessedPasswords, isFalse);
    expect(await propfind(state, state.credentials.password), 403);
    cubit.unblockClient('127.0.0.1');
    state = cubit.state as DriveSharing;
    expect(await propfind(state, state.credentials.password), 207);
    await cubit.close();
  });

  test('closing the cubit (vault locked) stops the server', () async {
    final cubit = newCubit(address: InternetAddress.loopbackIPv4);
    await cubit.start();
    final state = cubit.state as DriveSharing;
    await cubit.close();
    await expectLater(
      propfind(state, state.credentials.password),
      throwsA(isA<SocketException>()),
    );
  });

  test('folders can be hidden and the mode switched', () async {
    final cubit = newCubit(address: InternetAddress.loopbackIPv4);
    await cubit.start();
    cubit
      ..setFolderShared(DriveFolder.photos, shared: false)
      ..setReadOnly(readOnly: false);
    final state = cubit.state as DriveSharing;
    expect(state.excluded, {DriveFolder.photos});
    expect(state.readOnly, isFalse);
    await cubit.stop();
    expect(cubit.state, const DriveOff());
    await cubit.close();
  });
}
