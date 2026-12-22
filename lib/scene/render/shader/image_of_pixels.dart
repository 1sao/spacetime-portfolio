import 'dart:typed_data';
import 'dart:ui';

/// An image of [width] by [height] [pixels], each in RGBA with 8 bits a
/// channel, row by row.
///
/// Unlike `decodeImageFromPixels`, its future completes with the error if the
/// image cannot be made.
Future<Image> imageOfPixels(
  Uint32List pixels, {
  required int width,
  required int height,
}) async {
  final buffer = await ImmutableBuffer.fromUint8List(
    pixels.buffer.asUint8List(pixels.offsetInBytes, pixels.lengthInBytes),
  );
  try {
    final descriptor = ImageDescriptor.raw(
      buffer,
      width: width,
      height: height,
      pixelFormat: .rgba8888,
    );
    try {
      final codec = await descriptor.instantiateCodec();
      try {
        return (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } finally {
      descriptor.dispose();
    }
  } finally {
    buffer.dispose();
  }
}
