import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/vault_session.dart';
import 'package:mobilevault/features/vault/data/media_server.dart';
import 'package:mobilevault/features/vault/data/vault_repository.dart';
import 'package:mobilevault/utils/crypto_service.dart';

import '../../helpers/fakes.dart';

void main() {
  late VaultRepository repo;
  late MediaServer server;
  final client = HttpClient();
  final data = List.generate(700000, (i) => i % 251);

  setUp(() async {
    final crypto = CryptoService();
    repo = VaultRepository(
      session: VaultSession(crypto.newKey()),
      storage: await tempStorage(),
      crypto: crypto,
    );
    server = MediaServer(repo);
  });
  tearDown(() async {
    await server.close();
    await deleteTempDirs();
  });

  Future<(int, List<int>, HttpHeaders)> get(Uri url, {String? range}) async {
    final request = await client.getUrl(url);
    if (range != null) request.headers.set('Range', range);
    final response = await request.close();
    final body = await response.fold<List<int>>([], (a, b) => a..addAll(b));
    return (response.statusCode, body, response.headers);
  }

  test('streams decrypted video with byte ranges over 127.0.0.1', () async {
    final item = await repo.importStream(
      name: 'clip.mp4',
      content: Stream.value(data),
    );
    final url = await server.urlFor(item);
    expect(url.host, '127.0.0.1');
    expect(url.path, endsWith('.mp4'));

    final (status, body, headers) = await get(url);
    expect(status, 200);
    expect(body, data);
    expect(headers.contentType?.mimeType, 'video/mp4');
    expect(headers.value('accept-ranges'), 'bytes');

    // A seek into the middle, spanning two encrypted chunks.
    final (partStatus, part, partHeaders) = await get(
      url,
      range: 'bytes=262000-262999',
    );
    expect(partStatus, 206);
    expect(part, data.sublist(262000, 263000));
    expect(partHeaders.value('content-range'), 'bytes 262000-262999/700000');
  });

  test('released and unknown URLs give 404', () async {
    final item = await repo.importStream(
      name: 'a.mp4',
      content: Stream.value([1, 2, 3]),
    );
    final url = await server.urlFor(item);
    server.release(url);
    expect((await get(url)).$1, 404);
    expect((await get(url.replace(path: '/guess/media.mp4'))).$1, 404);
  });

  test('closing (vault locked) stops the server', () async {
    final item = await repo.importStream(
      name: 'a.mp4',
      content: Stream.value([1]),
    );
    final url = await server.urlFor(item);
    await server.close();
    await expectLater(get(url), throwsA(isA<SocketException>()));
  });
}
