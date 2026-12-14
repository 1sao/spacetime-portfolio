import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pixel_art.dart';

final hasPixelLabelsProvider = Provider<bool>(
  (ref) => ref.watch(
    pixelArtProvider.select(
      (pixelArt) => pixelArt?.effects.contains(PixelArtEffect.labels) ?? false,
    ),
  ),
);

/// Capital letters drawn with squares. It has no semantics.
class PixelText extends StatelessWidget {
  const PixelText(
    this.text, {
    super.key,
    required this.color,
    required this.height,
  });

  /// The letters' squares, in logical pixels. Smaller than the scene's art
  /// pixels, or the letters would be too large for a label.
  static const pixelSize = 2.0;

  static const _glyphWidth = 5;
  static const _glyphHeight = 7;
  static const _letterSpace = 1;

  final String text;
  final Color color;

  /// Of the line. The letters are in its middle.
  final double height;

  static bool canShow(String text) =>
      text.split('').every((letter) => letter == ' ' || _font[letter] != null);

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(
      (text.length * (_glyphWidth + _letterSpace) - _letterSpace) * pixelSize,
      height,
    ),
    painter: _PixelTextPainter(text, color),
  );
}

class _PixelTextPainter extends CustomPainter {
  _PixelTextPainter(this.text, this.color);

  final String text;
  final Color color;

  static const _shadow = Color(0xFF150B1C);

  late final _squares = Squares([
    for (final (index, letter) in text.split('').indexed)
      for (final (row, bits) in (_font[letter] ?? const <int>[]).indexed)
        for (var column = 0; column < PixelText._glyphWidth; column++)
          if (bits >> (PixelText._glyphWidth - 1 - column) & 1 == 1)
            Offset(
              (index * (PixelText._glyphWidth + PixelText._letterSpace) +
                      column) *
                  PixelText.pixelSize,
              row * PixelText.pixelSize,
            ),
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    const pixel = PixelText.pixelSize;
    final top = ((size.height - PixelText._glyphHeight * pixel) / 2)
        .floorToDouble();
    canvas
      ..save()
      ..translate(pixel, top + pixel);
    _squares.draw(canvas, _shadow);
    canvas.translate(-pixel, -pixel);
    _squares.draw(canvas, color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PixelTextPainter oldDelegate) =>
      oldDelegate.text != text || oldDelegate.color != color;
}

/// Squares of [PixelText.pixelSize], drawn with one call.
class Squares {
  Squares(List<Offset> topLefts)
    : _centers = Float32List.fromList([
        for (final Offset(:dx, :dy) in topLefts) ...[
          dx + PixelText.pixelSize / 2,
          dy + PixelText.pixelSize / 2,
        ],
      ]);

  final Float32List _centers;

  void draw(Canvas canvas, Color color) => canvas.drawRawPoints(
    PointMode.points,
    _centers,
    Paint()
      ..color = color
      ..strokeWidth = PixelText.pixelSize
      ..strokeCap = StrokeCap.square
      ..isAntiAlias = false,
  );
}

/// Seven rows for each letter, with the left column in the highest bit.
const _font = <String, List<int>>{
  'A': [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
  'B': [0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E],
  'C': [0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E],
  'D': [0x1E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x1E],
  'E': [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F],
  'F': [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10],
  'G': [0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0E],
  'H': [0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
  'I': [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x1F],
  'J': [0x07, 0x02, 0x02, 0x02, 0x02, 0x12, 0x0C],
  'K': [0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11],
  'L': [0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F],
  'M': [0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11],
  'N': [0x11, 0x19, 0x19, 0x15, 0x13, 0x13, 0x11],
  'O': [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
  'P': [0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10],
  'Q': [0x0E, 0x11, 0x11, 0x11, 0x15, 0x12, 0x0D],
  'R': [0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11],
  'S': [0x0F, 0x10, 0x10, 0x0E, 0x01, 0x01, 0x1E],
  'T': [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
  'U': [0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
  'V': [0x11, 0x11, 0x11, 0x11, 0x0A, 0x0A, 0x04],
  'W': [0x11, 0x11, 0x11, 0x15, 0x15, 0x1B, 0x11],
  'X': [0x11, 0x0A, 0x0A, 0x04, 0x0A, 0x0A, 0x11],
  'Y': [0x11, 0x11, 0x0A, 0x04, 0x04, 0x04, 0x04],
  'Z': [0x1F, 0x01, 0x02, 0x04, 0x08, 0x10, 0x1F],
  '&': [0x0C, 0x12, 0x14, 0x08, 0x15, 0x12, 0x0D],
};
