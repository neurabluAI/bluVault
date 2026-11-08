import 'dart:math';

/// A parsed HTTP `Range: bytes=…` header.
sealed class ByteRange {
  const ByteRange();

  /// Parses a single byte range for content of [size] bytes. Returns
  /// [WholeContent] when there is no usable range header and
  /// [UnsatisfiableRange] when the range lies outside the content.
  static ByteRange parse(String? header, int size) {
    if (header == null || !header.startsWith('bytes=')) {
      return const WholeContent();
    }
    final spec = header.substring(6).trim();
    if (spec.contains(',')) return const WholeContent(); // multiple ranges
    final dash = spec.indexOf('-');
    if (dash < 0) return const WholeContent();
    final first = spec.substring(0, dash).trim();
    final last = spec.substring(dash + 1).trim();
    int start;
    int end;
    if (first.isEmpty) {
      final suffix = int.tryParse(last);
      if (suffix == null || suffix == 0) return const UnsatisfiableRange();
      start = max(0, size - suffix);
      end = size;
    } else {
      final s = int.tryParse(first);
      if (s == null) return const WholeContent();
      start = s;
      final e = last.isEmpty ? size - 1 : int.tryParse(last);
      if (e == null) return const WholeContent();
      end = min(e + 1, size);
    }
    if (start >= size || start >= end) return const UnsatisfiableRange();
    return PartialContent(start, end);
  }
}

/// No (usable) range: send everything.
final class WholeContent extends ByteRange {
  /// Creates the value.
  const WholeContent();
}

/// The requested range can't be served (HTTP 416).
final class UnsatisfiableRange extends ByteRange {
  /// Creates the value.
  const UnsatisfiableRange();
}

/// Bytes from [start] up to (not including) [end] (HTTP 206).
final class PartialContent extends ByteRange {
  /// Creates the range.
  const PartialContent(this.start, this.end);

  /// First byte.
  final int start;

  /// One past the last byte.
  final int end;
}
