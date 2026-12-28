import 'dart:typed_data';
import 'dart:ui';

/// The pixels that [paint] draws on a canvas of [size], each in RGBA with 8
/// bits a channel, row by row.
Future<ByteData> drawnPixels(
  Size size,
  void Function(Canvas canvas) paint,
) async {
  final recorder = PictureRecorder();
  paint(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(size.width.toInt(), size.height.toInt());
  picture.dispose();
  final pixels = await image.toByteData();
  image.dispose();
  return pixels!;
}
