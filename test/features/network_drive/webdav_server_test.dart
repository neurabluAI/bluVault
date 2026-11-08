import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/vault_session.dart';
import 'package:mobilevault/features/network_drive/data/tls_identity.dart';
import 'package:mobilevault/features/network_drive/webdav/vault_drive.dart';
import 'package:mobilevault/features/network_drive/webdav/webdav_server.dart';
import 'package:mobilevault/features/vault/data/file_item.dart';
import 'package:mobilevault/features/vault/data/vault_item.dart';
import 'package:mobilevault/features/vault/data/vault_repository.dart';
import 'package:mobilevault/features/vault/logic/vault_cubit.dart';
import 'package:mobilevault/utils/crypto_service.dart';

import '../../helpers/fakes.dart';

class Reply {
  Reply(this.status, this.headers, this.body);
  final int status;
  final HttpHeaders headers;
  final List<int> body;
  String get text => utf8.decode(body);
}

void main() {
  late TlsIdentity identity;
  late VaultCubit vault;
  late VaultDrive drive;
  late WebDavServer server;
  late HttpClient client;
  late List<AccessLogEntry> log;
  late List<String> blocked;

  setUpAll(() async {
    final created = generateSelfSigned();
    identity = TlsIdentity(
      certificatePem: created.cert,
      privateKeyPem: created.key,
      fingerprint: await TlsIdentity.fingerprintOf(created.cert),
    );
  });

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
    drive = VaultDrive(vault);
    log = [];
    blocked = [];
    server = WebDavServer(
      drive: drive,
      username: 'vault',
      password: 'k7m2-p9qx-4tdw',
      readOnly: false,
      onAccess: log.add,
      onClientBlocked: blocked.add,
    );
    await server.start(
      InternetAddress.loopbackIPv4,
      0,
      identity.toSecurityContext(),
    );
    client = HttpClient()..badCertificateCallback = (_, _, _) => true;
  });

  tearDown(() async {
    client.close(force: true);
    await server.stop();
    await deleteTempDirs();
  });

  Future<Reply> send(
    String method,
    String path, {
    List<int>? body,
    Map<String, String> headers = const {},
    String? password = 'k7m2-p9qx-4tdw',
  }) async {
    final request = await client.openUrl(
      method,
      Uri.parse('https://127.0.0.1:${server.port}$path'),
    );
    if (password != null) {
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Basic ${base64Encode(utf8.encode('vault:$password'))}',
      );
    }
    headers.forEach(request.headers.set);
    if (body != null) {
      request.contentLength = body.length;
      request.add(body);
    }
    final response = await request.close();
    final bytes = await response.fold<List<int>>([], (a, b) => a..addAll(b));
    return Reply(response.statusCode, response.headers, bytes);
  }

  group('access', () {
    test(
      'requests without credentials get 401 with a Basic challenge',
      () async {
        final reply = await send('PROPFIND', '/', password: null);
        expect(reply.status, 401);
        expect(reply.headers.value('www-authenticate'), contains('Basic'));
        expect(blocked, isEmpty);
      },
    );

    test('a saved old password retried many times blocks nobody', () async {
      // Finder retries the previous session's saved password, often in
      // parallel; that must not lock the user out.
      await Future.wait([
        for (var i = 0; i < 30; i++)
          send('PROPFIND', '/', password: 'old-pass'),
      ]);
      expect(blocked, isEmpty);
      expect((await send('PROPFIND', '/')).status, 207);
    });

    test('10 different wrong passwords block that device', () async {
      for (var i = 0; i < 9; i++) {
        expect((await send('PROPFIND', '/', password: 'guess$i')).status, 401);
      }
      expect(blocked, isEmpty);
      await send('PROPFIND', '/', password: 'guess9');
      expect(blocked, ['127.0.0.1']);
      // Even the right password is refused now.
      expect((await send('PROPFIND', '/')).status, 403);

      server.unblock('127.0.0.1');
      expect((await send('PROPFIND', '/')).status, 207);
      // The count starts over after unblocking.
      await send('PROPFIND', '/', password: 'guess0');
      expect((await send('PROPFIND', '/')).status, 207);
    });

    test('blocked clients are refused', () async {
      server.blockedClients.add('127.0.0.1');
      expect((await send('PROPFIND', '/')).status, 403);
    });

    test('responses are never cached', () async {
      final reply = await send('PROPFIND', '/');
      expect(reply.headers.value('cache-control'), 'no-store');
    });
  });

  group('reading', () {
    test('OPTIONS announces class 2 only in read-write mode', () async {
      expect((await send('OPTIONS', '/')).headers.value('dav'), '1, 2');
      server.readOnly = true;
      expect((await send('OPTIONS', '/')).headers.value('dav'), '1');
    });

    test('PROPFIND lists the three folders', () async {
      final reply = await send('PROPFIND', '/', headers: {'Depth': '1'});
      expect(reply.status, 207);
      for (final href in [
        '<D:href>/</D:href>',
        '/Notes/',
        '/Photos/',
        '/Files/',
      ]) {
        expect(reply.text, contains(href));
      }
    });

    test('notes are listed as Markdown files and can be read', () async {
      await vault.saveNote(title: 'Bank & Co', body: 'IBAN DE00 1234');
      final listing = await send('PROPFIND', '/Notes', headers: {'Depth': '1'});
      expect(listing.text, contains('/Notes/Bank%20%26%20Co.md'));
      expect(listing.text, contains('Bank &amp; Co.md'));
      final reply = await send('GET', '/Notes/Bank%20%26%20Co.md');
      expect(reply.status, 200);
      expect(reply.text, 'IBAN DE00 1234');
    });

    test('files support HEAD and byte ranges', () async {
      final data = List.generate(1000, (i) => i % 256);
      await vault.importStream(name: 'scan.pdf', content: Stream.value(data));
      final head = await send('HEAD', '/Files/scan.pdf');
      expect(head.status, 200);
      expect(head.headers.contentLength, 1000);
      expect(head.headers.value('accept-ranges'), 'bytes');
      expect(head.body, isEmpty);

      final part = await send(
        'GET',
        '/Files/scan.pdf',
        headers: {'Range': 'bytes=100-199'},
      );
      expect(part.status, 206);
      expect(part.headers.value('content-range'), 'bytes 100-199/1000');
      expect(part.body, data.sublist(100, 200));

      final tail = await send(
        'GET',
        '/Files/scan.pdf',
        headers: {'Range': 'bytes=-10'},
      );
      expect(tail.body, data.sublist(990));

      final bad = await send(
        'GET',
        '/Files/scan.pdf',
        headers: {'Range': 'bytes=5000-'},
      );
      expect(bad.status, 416);
    });

    test('unknown paths and traversal attempts give 404', () async {
      expect((await send('GET', '/Nope/x')).status, 404);
      expect((await send('GET', '/Files/../../etc/passwd')).status, 404);
      expect((await send('PROPFIND', '/Files/a/b')).status, 404);
    });

    test('excluded folders are hidden', () async {
      await vault.importStream(name: 'IMG_1.jpg', content: Stream.value([1]));
      drive.excluded.add(DriveFolder.photos);
      final root = await send('PROPFIND', '/', headers: {'Depth': '1'});
      expect(root.text, isNot(contains('/Photos/')));
      expect((await send('GET', '/Photos/IMG_1.jpg')).status, 404);
    });

    test('a Spotlight marker keeps macOS from indexing the drive', () async {
      expect(
        (await send(
          'PROPFIND',
          '/.metadata_never_index',
          headers: {'Depth': '0'},
        )).status,
        207,
      );
    });
  });

  group('read-only mode', () {
    test('rejects every change', () async {
      await vault.saveNote(title: 'a', body: 'b');
      server.readOnly = true;
      expect((await send('PUT', '/Files/x.txt', body: [1])).status, 403);
      expect((await send('DELETE', '/Notes/a.md')).status, 403);
      expect(
        (await send(
          'MOVE',
          '/Notes/a.md',
          headers: {'Destination': '/Notes/b.md'},
        )).status,
        403,
      );
      expect((await send('LOCK', '/Notes/a.md')).status, 403);
      expect(vault.state.notes.single.title, 'a');
    });
  });

  group('writing', () {
    test('PUT creates a note from a Markdown file', () async {
      final reply = await send(
        'PUT',
        '/Notes/Ideas.md',
        body: utf8.encode('# Plan'),
      );
      expect(reply.status, 201);
      final note = vault.state.notes.single;
      expect(note.title, 'Ideas');
      expect(note.body, '# Plan');
    });

    test('PUT replaces an existing note body', () async {
      await vault.saveNote(title: 'Ideas', body: 'old');
      final reply = await send(
        'PUT',
        '/Notes/Ideas.md',
        body: utf8.encode('new'),
      );
      expect(reply.status, 204);
      expect(vault.state.notes.single.body, 'new');
    });

    test('PUT stores an encrypted file and replaces it on overwrite', () async {
      expect(
        (await send('PUT', '/Files/a.txt', body: utf8.encode('one'))).status,
        201,
      );
      expect(
        (await send('PUT', '/Files/a.txt', body: utf8.encode('two'))).status,
        204,
      );
      final file = vault.state.documents.single;
      expect(file.name, 'a.txt');
      expect(utf8.decode(await vault.repository.readContent(file)), 'two');
    });

    test('PUT to Photos stores a photo, to the root stores a file', () async {
      await send('PUT', '/Photos/p.jpg', body: [1, 2]);
      await send('PUT', '/root.txt', body: [3]);
      expect(vault.state.photos.single.name, 'p.jpg');
      expect(vault.state.documents.single.name, 'root.txt');
    });

    test('DELETE removes the item', () async {
      await vault.importStream(name: 'a.txt', content: Stream.value([1]));
      expect((await send('DELETE', '/Files/a.txt')).status, 204);
      expect(vault.state.items, isEmpty);
    });

    test('MOVE renames and moves between Photos and Files', () async {
      await vault.importStream(name: 'a.jpg', content: Stream.value([1]));
      final rename = await send(
        'MOVE',
        '/Photos/a.jpg',
        headers: {
          'Destination': 'https://127.0.0.1:${server.port}/Files/b.jpg',
        },
      );
      expect(rename.status, 201);
      final file = vault.state.items.whereType<FileItem>().single;
      expect(file.name, 'b.jpg');
      expect(file.kind, FileKind.document);
    });

    test('MOVE renames notes but never turns them into files', () async {
      await vault.saveNote(title: 'a', body: 'x');
      expect(
        (await send(
          'MOVE',
          '/Notes/a.md',
          headers: {'Destination': '/Notes/b.md'},
        )).status,
        201,
      );
      expect(vault.state.notes.single.title, 'b');
      expect(
        (await send(
          'MOVE',
          '/Notes/b.md',
          headers: {'Destination': '/Files/b.md'},
        )).status,
        403,
      );
    });

    test('MOVE without overwrite onto an existing name fails', () async {
      await vault.saveNote(title: 'a', body: '');
      await vault.saveNote(title: 'b', body: '');
      final reply = await send(
        'MOVE',
        '/Notes/a.md',
        headers: {'Destination': '/Notes/b.md', 'Overwrite': 'F'},
      );
      expect(reply.status, 412);
    });

    test('MKCOL creates folders, nested files go inside', () async {
      expect((await send('MKCOL', '/Files/Taxes')).status, 201);
      expect((await send('MKCOL', '/Files/Taxes/2025')).status, 201);
      expect((await send('MKCOL', '/Files/Taxes')).status, 405); // exists
      expect((await send('MKCOL', '/Files/Nope/deeper')).status, 409);
      expect((await send('MKCOL', '/Extra')).status, 405); // top level fixed

      expect(
        (await send('PUT', '/Files/Taxes/2025/scan.pdf', body: [1, 2])).status,
        201,
      );
      final listing = await send(
        'PROPFIND',
        '/Files/Taxes/2025',
        headers: {'Depth': '1'},
      );
      expect(listing.text, contains('/Files/Taxes/2025/'));
      expect(listing.text, contains('/Files/Taxes/2025/scan.pdf'));
      expect(listing.text, contains('<D:collection/>'));
      expect((await send('GET', '/Files/Taxes/2025/scan.pdf')).body, [1, 2]);

      final folder = vault.state.foldersIn(VaultSection.files, null).single;
      expect(folder.name, 'Taxes');
    });

    test('COPY duplicates files and whole folders', () async {
      await send('MKCOL', '/Files/A');
      await send('PUT', '/Files/A/x.txt', body: utf8.encode('hello'));
      final copyFile = await send(
        'COPY',
        '/Files/A/x.txt',
        headers: {'Destination': '/Files/x copy.txt'},
      );
      expect(copyFile.status, 201);
      expect((await send('GET', '/Files/x%20copy.txt')).text, 'hello');

      final copyFolder = await send(
        'COPY',
        '/Files/A',
        headers: {'Destination': '/Files/B'},
      );
      expect(copyFolder.status, 201);
      expect((await send('GET', '/Files/B/x.txt')).text, 'hello');
      // The original is untouched.
      expect((await send('GET', '/Files/A/x.txt')).text, 'hello');
    });

    test('COPY a note and a photo into Files', () async {
      await vault.saveNote(title: 'Plan', body: 'b');
      expect(
        (await send(
          'COPY',
          '/Notes/Plan.md',
          headers: {'Destination': '/Notes/Plan 2.md'},
        )).status,
        201,
      );
      expect(vault.state.notesIn(null).map((n) => n.title).toSet(), {
        'Plan',
        'Plan 2',
      });
      await send('PUT', '/Photos/p.jpg', body: [5]);
      expect(
        (await send(
          'COPY',
          '/Photos/p.jpg',
          headers: {'Destination': '/Files/p.jpg'},
        )).status,
        201,
      );
      expect(vault.state.documentsIn(null).single.name, 'p.jpg');
    });

    test('MOVE folders, but never into themselves', () async {
      await send('MKCOL', '/Files/A');
      await send('MKCOL', '/Files/A/B');
      await send('PUT', '/Files/A/B/f.txt', body: [1]);
      expect(
        (await send(
          'MOVE',
          '/Files/A',
          headers: {'Destination': '/Files/A/B/A'},
        )).status,
        409,
      );
      expect(
        (await send(
          'MOVE',
          '/Files/A/B',
          headers: {'Destination': '/Files/Moved'},
        )).status,
        201,
      );
      expect((await send('GET', '/Files/Moved/f.txt')).body, [1]);
      expect(
        (await send(
          'MOVE',
          '/Files/Moved',
          headers: {'Destination': '/Photos/Moved'},
        )).status,
        403,
      );
    });

    test('DELETE removes a folder with its contents', () async {
      await send('MKCOL', '/Files/A');
      await send('PUT', '/Files/A/f.txt', body: [1]);
      expect((await send('DELETE', '/Files/A')).status, 204);
      expect(vault.state.items, isEmpty);
      expect((await send('DELETE', '/Files')).status, 403);
    });

    test('read-only mode refuses MKCOL and COPY', () async {
      await send('PUT', '/Files/a.txt', body: [1]);
      server.readOnly = true;
      expect((await send('MKCOL', '/Files/X')).status, 403);
      expect(
        (await send(
          'COPY',
          '/Files/a.txt',
          headers: {'Destination': '/Files/b.txt'},
        )).status,
        403,
      );
    });

    test('LOCK returns a token and UNLOCK accepts it', () async {
      final lock = await send('LOCK', '/Files/new.txt');
      expect(lock.status, 200);
      final token = lock.headers.value('lock-token')!;
      expect(token, startsWith('<opaquelocktoken:'));
      expect(lock.text, contains('lockdiscovery'));
      expect(
        (await send(
          'UNLOCK',
          '/Files/new.txt',
          headers: {'Lock-Token': token},
        )).status,
        204,
      );
    });

    test('Finder helper files live in memory only', () async {
      expect((await send('PUT', '/Files/._a.txt', body: [7, 7])).status, 201);
      expect((await send('PUT', '/.DS_Store', body: [1])).status, 201);
      expect((await send('GET', '/Files/._a.txt')).body, [7, 7]);
      expect(vault.state.items, isEmpty);
      expect(log.where((e) => e.path.contains('._')), isEmpty);
      expect((await send('DELETE', '/Files/._a.txt')).status, 204);
      expect((await send('GET', '/Files/._a.txt')).status, 404);
    });

    test('content requests are logged with client and status', () async {
      await send('PUT', '/Files/a.txt', body: [1]);
      await send('GET', '/Files/a.txt');
      expect(log.map((e) => '${e.method} ${e.path} ${e.status}'), [
        'PUT /Files/a.txt 201',
        'GET /Files/a.txt 200',
      ]);
      expect(log.first.client, '127.0.0.1');
    });
  });

  group('Finder-style streaming uploads', () {
    test('a stalled chunked upload does not block other requests', () async {
      // Finder streams a file only as fast as it copies it, and sends other
      // requests (helper files, locks) in between. This used to deadlock.
      final slow = await client.openUrl(
        'PUT',
        Uri.parse('https://127.0.0.1:${server.port}/Photos/big.jpg'),
      );
      slow.headers
        ..set(
          HttpHeaders.authorizationHeader,
          'Basic ${base64Encode(utf8.encode('vault:k7m2-p9qx-4tdw'))}',
        )
        ..chunkedTransferEncoding = true;
      slow.add(List.filled(1000, 1));
      await slow.flush();

      final other = await send(
        'PUT',
        '/Photos/._big.jpg',
        body: [1, 2, 3],
      ).timeout(const Duration(seconds: 5));
      expect(other.status, 201);
      final small = await send(
        'PUT',
        '/Files/small.txt',
        body: [4],
      ).timeout(const Duration(seconds: 5));
      expect(small.status, 201);

      slow.add(List.filled(500000, 2));
      final response = await slow.close();
      await response.drain<void>();
      expect(response.statusCode, 201);
      final photo = vault.state.photos.single;
      expect(photo.size, 501000);
    });

    test('create-empty then streamed content leaves one file', () async {
      expect((await send('PUT', '/Photos/a.jpg', body: [])).status, 201);
      expect((await send('PUT', '/Photos/a.jpg', body: [9, 9, 9])).status, 204);
      final photo = vault.state.photos.single;
      expect(photo.name, 'a.jpg');
      expect(await vault.repository.readContent(photo), [9, 9, 9]);
    });
  });
}
