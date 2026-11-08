import 'dart:typed_data';
import 'dart:ui' as ui;

/// Makes small previews for photos.
abstract interface class ThumbnailGenerator {
  /// Returns a PNG preview of [imageBytes], or `null` if the image can't be
  /// decoded.
  Future<Uint8List?> create(Uint8List imageBytes);
}

/// [ThumbnailGenerator] using the engine's image codecs, so formats the
/// platform supports (JPEG, PNG, HEIC on iOS, …) work without extra
/// packages. Everything happens in memory.
class EngineThumbnailGenerator implements ThumbnailGenerator {
  /// Creates the generator. [size] is the width of the preview in pixels.
  const EngineThumbnailGenerator({this.size = 256});

  /// Preview width in pixels.
  final int size;

  @override
  Future<Uint8List?> create(Uint8List imageBytes) async {
    try {
      final codec = await ui.instantiateImageCodec(
        imageBytes,
        targetWidth: size,
      );
      final frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      codec.dispose();
      return data?.buffer.asUint8List();
    } on Object {
      return null;
    }
  }
}
