import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math';

import 'vault_drive.dart';

/// One request in the access log.
class AccessLogEntry {
  /// Creates an entry.
  const AccessLogEntry({
    required this.time,
    required this.client,
    required this.method,
    required this.path,
    required this.status,
  });

  /// When the request finished.
  final DateTime time;

  /// Client IP address.
  final String client;

  /// HTTP method.
  final String method;

  /// Decoded path.
  final String path;

  /// HTTP status sent back.
  final int status;
}

/// Minimal WebDAV server (RFC 4918 subset) for macOS Finder, Windows
/// Explorer and Linux file managers.
///
/// - TLS only, Basic auth with one-time session credentials.
/// - In read-only mode it announces DAV class 1, so Finder mounts the drive
///   read-only; read-write mode announces class 2 with (fake, in-memory)
///   locks, which Finder needs before it writes.
/// - A device that tries too many *different* wrong passwords is blocked
///   (see [maxDistinctFailures]); sharing continues for everyone else.
class WebDavServer {
  /// Creates the server. Call [start] to listen.
  WebDavServer({
    required this.drive,
    required this.username,
    required this.password,
    this.readOnly = true,
    this.onAccess,
    this.onRequest,
    this.onDebug,
    this.onClientBlocked,
    this.maxDistinctFailures = 10,
  });

  /// The vault as a file system.
  final VaultDrive drive;

  /// Session user name.
  final String username;

  /// Session password.
  final String password;

  /// Whether changes from clients are rejected. Can change while running;
  /// clients see the new mode after reconnecting.
  bool readOnly;

  /// Called after each request that touched content or failed.
  final void Function(AccessLogEntry entry)? onAccess;

  /// Called for every authenticated request, including listings.
  final void Function()? onRequest;

  /// Called with one diagnostic line per request (method, path, status,
  /// relevant headers). Never contains credentials or content.
  final void Function(String line)? onDebug;

  /// Called when a device gets blocked for guessing passwords.
  final void Function(String client)? onClientBlocked;

  /// Wrong passwords tolerated per session.
  ///
  /// Only distinct passwords count: Finder retries a saved (old) password
  /// many times and in parallel, which must not lock anyone out. Guessing
  /// needs different passwords, and the session password has ~59 bits.
  final int maxDistinctFailures;

  /// Clients whose requests are refused.
  final Set<String> blockedClients = {};

  HttpServer? _server;

  /// Per device: hashes of the distinct wrong credentials it sent. Only
  /// hashes are kept, never the typed passwords.
  final Map<String, Set<int>> _failures = {};
  final Map<String, String> _locks = {};
  final Random _random = Random.secure();

  /// Port the server listens on (after [start]).
  int get port => _server?.port ?? 0;

  /// Whether the server is listening.
  bool get isRunning => _server != null;

  /// Starts listening on [address]:[port] with [tls].
  Future<void> start(
    InternetAddress address,
    int port,
    SecurityContext tls,
  ) async {
    await serve(await HttpServer.bindSecure(address, port, tls));
  }

  /// Serves requests from an already bound [server] (used by tests).
  Future<void> serve(HttpServer server) async {
    server.autoCompress = false;
    server.idleTimeout = const Duration(seconds: 30);
    _server = server;
    server.listen(
      (request) => unawaited(_handle(request)),
      onError: (Object e) =>
          developer.log('Server error', name: 'webdav', error: e),
    );
  }

  /// Stops the server and closes all connections.
  Future<void> stop() async {
    final server = _server;
    _server = null;
    await server?.close(force: true);
  }

  // ----------------------------------------------------------------- plumbing

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    final client = request.connectionInfo?.remoteAddress.address ?? '?';
    final segments = request.uri.pathSegments
        .where((s) => s.isNotEmpty)
        .toList();
    final path = '/${segments.join('/')}';
    var status = HttpStatus.internalServerError;
    onDebug?.call('> ${_describe(request, path, 0)}');
    response.headers
      ..set(HttpHeaders.cacheControlHeader, 'no-store')
      ..set('X-Content-Type-Options', 'nosniff');
    try {
      if (blockedClients.contains(client)) {
        status = await _status(response, HttpStatus.forbidden);
        await request.drain<void>();
        return;
      }
      if (!_authorized(request, client)) {
        response.headers.set(
          HttpHeaders.wwwAuthenticateHeader,
          'Basic realm="MobileVault", charset="UTF-8"',
        );
        status = await _status(response, HttpStatus.unauthorized);
        await request.drain<void>();
        return;
      }
      onRequest?.call();
      status = await _dispatch(request, segments);
    } on DriveException catch (e) {
      status = await _status(response, e.status);
    } on Object catch (e, stack) {
      developer.log(
        'Request failed',
        name: 'webdav',
        error: e,
        stackTrace: stack,
      );
      try {
        status = await _status(response, HttpStatus.internalServerError);
      } on Object {
        // Headers were already sent; the connection is closed below.
      }
    } finally {
      await response.close().catchError((_) {});
      onDebug?.call(_describe(request, path, status));
      if (_shouldLog(request.method, segments, status)) {
        onAccess?.call(
          AccessLogEntry(
            time: DateTime.now(),
            client: client,
            method: request.method,
            path: path,
            status: status,
          ),
        );
      }
    }
  }

  static String _describe(HttpRequest request, String path, int status) {
    final h = request.headers;
    final details = [
      for (final name in const [
        'depth',
        'destination',
        'overwrite',
        'if',
        'lock-token',
        'range',
        'expect',
        'transfer-encoding',
        'content-length',
        'x-expected-entity-length',
      ])
        if (h.value(name) != null) '$name=${h.value(name)}',
    ];
    return '${request.method} $path -> $status ${details.join(' ')}';
  }

  bool _authorized(HttpRequest request, String client) {
    final header = request.headers.value(HttpHeaders.authorizationHeader);
    if (header == null || !header.startsWith('Basic ')) return false;
    String decoded;
    try {
      decoded = utf8.decode(base64Decode(header.substring(6).trim()));
    } on FormatException {
      decoded = '';
    }
    final ok = _constantTimeEquals(decoded, '$username:$password');
    if (!ok) {
      final tried = _failures.putIfAbsent(client, () => <int>{})
        ..add(decoded.hashCode);
      if (tried.length >= maxDistinctFailures && blockedClients.add(client)) {
        onClientBlocked?.call(client);
      }
    }
    return ok;
  }

  /// Lets a blocked device connect again and resets its wrong attempts.
  void unblock(String client) {
    blockedClients.remove(client);
    _failures.remove(client);
  }

  static bool _constantTimeEquals(String a, String b) {
    final x = utf8.encode(a);
    final y = utf8.encode(b);
    var diff = x.length ^ y.length;
    for (var i = 0; i < max(x.length, y.length); i++) {
      diff |= (i < x.length ? x[i] : 0) ^ (i < y.length ? y[i] : 0);
    }
    return diff == 0;
  }

  bool _shouldLog(String method, List<String> segments, int status) {
    if (segments.isNotEmpty && VaultDrive.isJunk(segments.last)) return false;
    if (status == HttpStatus.unauthorized || status >= 500) return true;
    return const {'GET', 'PUT', 'DELETE', 'MOVE'}.contains(method);
  }

  Future<int> _dispatch(HttpRequest request, List<String> segments) async {
    const writes = {'PUT', 'DELETE', 'MOVE', 'MKCOL', 'PROPPATCH', 'LOCK'};
    if (readOnly && writes.contains(request.method)) {
      await request.drain<void>();
      return _status(request.response, HttpStatus.forbidden);
    }
    return switch (request.method) {
      'OPTIONS' => _options(request),
      'PROPFIND' => _propfind(request, segments),
      'GET' => _get(request, segments, withBody: true),
      'HEAD' => _get(request, segments, withBody: false),
      // The drive orders changes itself; uploads stream in parallel.
      'PUT' => _put(request, segments),
      'DELETE' => _delete(request, segments),
      'MOVE' => _move(request, segments),
      'LOCK' => _lock(request, segments),
      'UNLOCK' => _unlock(request),
      'PROPPATCH' => _proppatch(request, segments),
      // No subfolders and no server-side copies.
      'MKCOL' || 'COPY' => _drainAndStatus(request, HttpStatus.forbidden),
      _ => _drainAndStatus(request, HttpStatus.methodNotAllowed),
    };
  }

  Future<int> _drainAndStatus(HttpRequest request, int status) async {
    await request.drain<void>();
    return _status(request.response, status);
  }

  static Future<int> _status(HttpResponse response, int status) async {
    response
      ..statusCode = status
      ..contentLength = 0;
    return status;
  }

  // ------------------------------------------------------------------ methods

  Future<int> _options(HttpRequest request) async {
    await request.drain<void>();
    request.response.headers
      ..set('DAV', readOnly ? '1' : '1, 2')
      ..set('MS-Author-Via', 'DAV')
      ..set(
        HttpHeaders.allowHeader,
        readOnly
            ? 'OPTIONS, GET, HEAD, PROPFIND'
            : 'OPTIONS, GET, HEAD, PROPFIND, PUT, DELETE, MOVE, LOCK, '
                  'UNLOCK, PROPPATCH',
      );
    return _status(request.response, HttpStatus.ok);
  }

  Future<int> _propfind(HttpRequest request, List<String> segments) async {
    await request.drain<void>();
    final entry = drive.resolve(segments);
    if (entry == null) return _status(request.response, HttpStatus.notFound);
    final depth = request.headers.value('Depth') ?? 'infinity';
    final base = segments.map(Uri.encodeComponent).join('/');
    final out = StringBuffer()
      ..write('<?xml version="1.0" encoding="utf-8"?>')
      ..write('<D:multistatus xmlns:D="DAV:">');
    _writeResponse(out, entry, base);
    if (depth != '0') {
      switch (entry) {
        case RootEntry():
          for (final folder in drive.sharedFolders) {
            _writeResponse(
              out,
              FolderEntry(folder),
              Uri.encodeComponent(folder.label),
            );
          }
        case FolderEntry(:final folder):
          for (final child in drive.entriesOf(folder)) {
            _writeResponse(
              out,
              child,
              '$base/${Uri.encodeComponent(child.name)}',
            );
          }
        default:
          break;
      }
    }
    out.write('</D:multistatus>');
    final bytes = utf8.encode(out.toString());
    request.response
      ..statusCode = 207
      ..headers.contentType = ContentType(
        'application',
        'xml',
        charset: 'utf-8',
      )
      ..contentLength = bytes.length
      ..add(bytes);
    return 207;
  }

  void _writeResponse(StringBuffer out, DriveEntry entry, String encodedPath) {
    final isCollection = entry is RootEntry || entry is FolderEntry;
    final href = isCollection
        ? '/$encodedPath${encodedPath.isEmpty ? '' : '/'}'
        : '/$encodedPath';
    final (created, modified, etag) = switch (entry) {
      ItemEntry(:final item) => (
        item.createdAt,
        item.updatedAt,
        '"${item.id}-${item.updatedAt.millisecondsSinceEpoch}"',
      ),
      _ => (_epoch, _epoch, null),
    };
    final name = switch (entry) {
      RootEntry() => 'MobileVault',
      FolderEntry(:final folder) => folder.label,
      ItemEntry(:final name) => name,
      JunkEntry(:final path) => path.split('/').last,
      NeverIndexEntry() => VaultDrive.neverIndexName,
    };
    out
      ..write('<D:response><D:href>${_xml(href)}</D:href>')
      ..write('<D:propstat><D:prop>')
      ..write('<D:displayname>${_xml(name)}</D:displayname>')
      ..write(
        '<D:creationdate>${created.toUtc().toIso8601String()}</D:creationdate>',
      )
      ..write(
        '<D:getlastmodified>${HttpDate.format(modified)}</D:getlastmodified>',
      );
    if (isCollection) {
      out.write('<D:resourcetype><D:collection/></D:resourcetype>');
    } else {
      out
        ..write('<D:resourcetype/>')
        ..write(
          '<D:getcontentlength>${drive.sizeOf(entry)}</D:getcontentlength>',
        )
        ..write(
          '<D:getcontenttype>${_xml(drive.contentTypeOf(entry))}</D:getcontenttype>',
        );
      if (etag != null) out.write('<D:getetag>${_xml(etag)}</D:getetag>');
    }
    if (!readOnly) {
      out.write(
        '<D:supportedlock><D:lockentry><D:lockscope><D:exclusive/></D:lockscope>'
        '<D:locktype><D:write/></D:locktype></D:lockentry></D:supportedlock>',
      );
    }
    out.write(
      '</D:prop><D:status>HTTP/1.1 200 OK</D:status></D:propstat></D:response>',
    );
  }

  static final DateTime _epoch = DateTime.utc(2026);

  Future<int> _get(
    HttpRequest request,
    List<String> segments, {
    required bool withBody,
  }) async {
    await request.drain<void>();
    final response = request.response;
    final entry = drive.resolve(segments);
    if (entry == null) return _status(response, HttpStatus.notFound);
    if (entry is RootEntry || entry is FolderEntry) {
      return _status(response, HttpStatus.ok);
    }
    final size = drive.sizeOf(entry);
    var start = 0;
    var end = size;
    var status = HttpStatus.ok;
    final range = _parseRange(
      request.headers.value(HttpHeaders.rangeHeader),
      size,
    );
    if (range == _invalidRange) {
      response.headers.set(HttpHeaders.contentRangeHeader, 'bytes */$size');
      return _status(response, HttpStatus.requestedRangeNotSatisfiable);
    }
    if (range != null) {
      (start, end) = range;
      status = HttpStatus.partialContent;
      response.headers.set(
        HttpHeaders.contentRangeHeader,
        'bytes $start-${end - 1}/$size',
      );
    }
    response
      ..statusCode = status
      ..contentLength = end - start
      ..headers.set(HttpHeaders.contentTypeHeader, drive.contentTypeOf(entry))
      ..headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
    if (entry is ItemEntry) {
      response.headers
        ..set(
          HttpHeaders.lastModifiedHeader,
          HttpDate.format(entry.item.updatedAt),
        )
        ..set(
          HttpHeaders.etagHeader,
          '"${entry.item.id}-${entry.item.updatedAt.millisecondsSinceEpoch}"',
        );
    }
    if (withBody && end > start) {
      await response.addStream(drive.read(entry, start, end));
    }
    return status;
  }

  static const (int, int) _invalidRange = (-1, -1);

  /// Parses a single `bytes=` range. Returns `null` for "whole file" and
  /// [_invalidRange] when the range can't be satisfied.
  static (int, int)? _parseRange(String? header, int size) {
    if (header == null || !header.startsWith('bytes=')) return null;
    final spec = header.substring(6).trim();
    if (spec.contains(',')) return null; // multiple ranges: send everything
    final dash = spec.indexOf('-');
    if (dash < 0) return null;
    final first = spec.substring(0, dash).trim();
    final last = spec.substring(dash + 1).trim();
    int start;
    int end;
    if (first.isEmpty) {
      final suffix = int.tryParse(last);
      if (suffix == null || suffix == 0) return _invalidRange;
      start = max(0, size - suffix);
      end = size;
    } else {
      final s = int.tryParse(first);
      if (s == null) return null;
      start = s;
      final e = last.isEmpty ? size - 1 : int.tryParse(last);
      if (e == null) return null;
      end = min(e + 1, size);
    }
    if (start >= size || start >= end) return _invalidRange;
    return (start, end);
  }

  Future<int> _put(HttpRequest request, List<String> segments) async {
    final existing = drive.resolve(segments);
    if (existing is RootEntry || existing is FolderEntry) {
      await request.drain<void>();
      return _status(request.response, HttpStatus.methodNotAllowed);
    }
    final created = await drive.put(segments, request);
    return _status(
      request.response,
      created ? HttpStatus.created : HttpStatus.noContent,
    );
  }

  Future<int> _delete(HttpRequest request, List<String> segments) async {
    await request.drain<void>();
    final entry = drive.resolve(segments);
    if (entry == null) return _status(request.response, HttpStatus.notFound);
    await drive.delete(entry);
    _locks.remove(segments.join('/'));
    return _status(request.response, HttpStatus.noContent);
  }

  Future<int> _move(HttpRequest request, List<String> segments) async {
    await request.drain<void>();
    final entry = drive.resolve(segments);
    if (entry == null) return _status(request.response, HttpStatus.notFound);
    final destinationHeader = request.headers.value('Destination');
    if (destinationHeader == null) {
      return _status(request.response, HttpStatus.badRequest);
    }
    final destination = Uri.parse(destinationHeader).pathSegments
        .where((s) => s.isNotEmpty)
        .toList();
    final overwrite = request.headers.value('Overwrite')?.toUpperCase() != 'F';
    final created = await drive.move(entry, destination, overwrite: overwrite);
    return _status(
      request.response,
      created ? HttpStatus.created : HttpStatus.noContent,
    );
  }

  /// Locks are only remembered, not enforced: there is a single user, and
  /// Finder simply needs the server to support them before it writes.
  Future<int> _lock(HttpRequest request, List<String> segments) async {
    await request.drain<void>();
    final path = segments.join('/');
    final token =
        _locks[path] ??
        'opaquelocktoken:${List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
    _locks[path] = token;
    final body = utf8.encode(
      '<?xml version="1.0" encoding="utf-8"?>'
      '<D:prop xmlns:D="DAV:"><D:lockdiscovery><D:activelock>'
      '<D:locktype><D:write/></D:locktype>'
      '<D:lockscope><D:exclusive/></D:lockscope>'
      '<D:depth>0</D:depth><D:timeout>Second-3600</D:timeout>'
      '<D:locktoken><D:href>$token</D:href></D:locktoken>'
      '<D:lockroot><D:href>/${_xml(segments.map(Uri.encodeComponent).join('/'))}</D:href></D:lockroot>'
      '</D:activelock></D:lockdiscovery></D:prop>',
    );
    request.response
      ..statusCode = HttpStatus.ok
      ..headers.set('Lock-Token', '<$token>')
      ..headers.contentType = ContentType(
        'application',
        'xml',
        charset: 'utf-8',
      )
      ..contentLength = body.length
      ..add(body);
    return HttpStatus.ok;
  }

  Future<int> _unlock(HttpRequest request) async {
    await request.drain<void>();
    final token = request.headers
        .value('Lock-Token')
        ?.replaceAll(RegExp('[<>]'), '');
    _locks.removeWhere((_, value) => value == token);
    return _status(request.response, HttpStatus.noContent);
  }

  /// Properties can't be stored; answer "OK" so clients don't complain.
  Future<int> _proppatch(HttpRequest request, List<String> segments) async {
    await request.drain<void>();
    if (drive.resolve(segments) == null) {
      return _status(request.response, HttpStatus.notFound);
    }
    final href = '/${segments.map(Uri.encodeComponent).join('/')}';
    final body = utf8.encode(
      '<?xml version="1.0" encoding="utf-8"?>'
      '<D:multistatus xmlns:D="DAV:"><D:response><D:href>${_xml(href)}</D:href>'
      '<D:propstat><D:prop/><D:status>HTTP/1.1 200 OK</D:status></D:propstat>'
      '</D:response></D:multistatus>',
    );
    request.response
      ..statusCode = 207
      ..headers.contentType = ContentType(
        'application',
        'xml',
        charset: 'utf-8',
      )
      ..contentLength = body.length
      ..add(body);
    return 207;
  }

  static String _xml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
