import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math';

import '../../../utils/byte_range.dart';
import 'file_item.dart';
import 'vault_repository.dart';

/// Streams decrypted videos and audio to the platform media player.
///
/// The players (AVPlayer, ExoPlayer) can only play files or URLs. To avoid
/// writing decrypted content to disk, this serves it from memory over
/// HTTP on the loopback interface (`127.0.0.1`, unreachable from the
/// network). Each item gets a random 128-bit token URL that is revoked when
/// the player closes; byte ranges are decrypted chunk by chunk, so seeking
/// works without decrypting the whole file. The server stops when the vault
/// locks.
class MediaServer {
  /// Creates the server for [repository]. It starts on first use.
  MediaServer(this._repository);

  final VaultRepository _repository;
  final Map<String, FileItem> _items = {};
  final Random _random = Random.secure();
  HttpServer? _server;
  Future<HttpServer>? _starting;

  /// Returns a playback URL for [item]. Call [release] when done.
  Future<Uri> urlFor(FileItem item) async {
    final server = await (_starting ??= _start());
    final token = List.generate(
      16,
      (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    _items[token] = item;
    // The extension helps players that guess the format from the URL.
    final dot = item.name.lastIndexOf('.');
    final ext = dot > 0 ? item.name.substring(dot) : '';
    return Uri.parse('http://127.0.0.1:${server.port}/$token/media$ext');
  }

  /// Revokes a URL from [urlFor].
  void release(Uri url) {
    if (url.pathSegments.isNotEmpty) _items.remove(url.pathSegments.first);
  }

  /// Stops the server and revokes all URLs.
  Future<void> close() async {
    _items.clear();
    final server = _server;
    _server = null;
    _starting = null;
    await server?.close(force: true);
  }

  Future<HttpServer> _start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.autoCompress = false;
    _server = server;
    server.listen(
      (request) => unawaited(_handle(request)),
      onError: (Object e) =>
          developer.log('Media server error', name: 'media', error: e),
    );
    return server;
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    try {
      await request.drain<void>();
      final segments = request.uri.pathSegments;
      final item = segments.isEmpty ? null : _items[segments.first];
      final remote = request.connectionInfo?.remoteAddress;
      if (item == null || remote == null || !remote.isLoopback) {
        response
          ..statusCode = HttpStatus.notFound
          ..contentLength = 0;
        return;
      }
      if (request.method != 'GET' && request.method != 'HEAD') {
        response
          ..statusCode = HttpStatus.methodNotAllowed
          ..contentLength = 0;
        return;
      }
      var start = 0;
      var end = item.size;
      response.statusCode = HttpStatus.ok;
      switch (ByteRange.parse(
        request.headers.value(HttpHeaders.rangeHeader),
        item.size,
      )) {
        case UnsatisfiableRange():
          response
            ..statusCode = HttpStatus.requestedRangeNotSatisfiable
            ..headers.set(
              HttpHeaders.contentRangeHeader,
              'bytes */${item.size}',
            )
            ..contentLength = 0;
          return;
        case PartialContent(start: final s, end: final e):
          (start, end) = (s, e);
          response
            ..statusCode = HttpStatus.partialContent
            ..headers.set(
              HttpHeaders.contentRangeHeader,
              'bytes $start-${end - 1}/${item.size}',
            );
        case WholeContent():
          break;
      }
      response
        ..contentLength = end - start
        ..headers.set(HttpHeaders.contentTypeHeader, item.mimeType)
        ..headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
      if (request.method == 'GET' && end > start) {
        await response.addStream(
          _repository.openContent(item, start: start, end: end),
        );
      }
    } on Object catch (e) {
      // Players often abort requests while seeking; that's expected.
      developer.log('Media request ended', name: 'media', error: e);
    } finally {
      await response.close().catchError((_) {});
    }
  }
}
