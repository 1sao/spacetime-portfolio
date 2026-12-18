import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'square_reveal.dart';

/// Capital letters drawn with squares. It has no semantics.
class PixelText extends StatelessWidget {
  const PixelText(
    this.text, {
    super.key,
    required this.color,
    required this.height,
    this.reveal,
  });

  /// The size of the letters' squares, in logical pixels: about 2, and whole
  /// device pixels, or the squares would differ in size. Smaller than the
  /// scene's art pixels, or the letters would be too large for a label.
  static double squareSizeOf(double devicePixelRatio) =>
      math.max(1, (2 * devicePixelRatio).round()) / devicePixelRatio;

  static const _glyphWidth = 5;
  static const _glyphHeight = 7;
  static const _letterSpace = 1;

  final String text;
  final Color color;

  /// Of the line. The letters are in its middle.
  final double height;

  /// Shows the letters a few squares at a time. With null, they all show.
  final PixelTextReveal? reveal;

  static bool canShow(String text) =>
      text.split('').every((letter) => letter == ' ' || _font[letter] != null);

  @override
  Widget build(BuildContext context) {
    final squareSize = squareSizeOf(MediaQuery.devicePixelRatioOf(context));
    return CustomPaint(
      size: Size(
        (text.length * (_glyphWidth + _letterSpace) - _letterSpace) *
            squareSize,
        height,
      ),
      painter: _PixelTextPainter(text, color, squareSize, reveal),
    );
  }
}

/// How [PixelText] shows its letters a few squares at a time: with [pattern],
/// as [progress] runs from 0 to 1.
class PixelTextReveal {
  const PixelTextReveal({
    required this.pattern,
    required this.progress,
    required this.isFromRight,
    required this.leadingColor,
    required this.beamColor,
  });

  final SquareReveal pattern;
  final Animation<double> progress;

  /// Whether the reveal starts at the right end of the text.
  final bool isFromRight;

  /// Of the squares of [RevealedSquareKind.leading].
  final Color leadingColor;

  /// Of the squares of [RevealedSquareKind.beam].
  final Color beamColor;

  @override
  bool operator ==(Object other) =>
      other is PixelTextReveal &&
      other.pattern == pattern &&
      other.progress == progress &&
      other.isFromRight == isFromRight &&
      other.leadingColor == leadingColor &&
      other.beamColor == beamColor;

  @override
  int get hashCode =>
      Object.hash(pattern, progress, isFromRight, leadingColor, beamColor);
}

class _PixelTextPainter extends CustomPainter {
  _PixelTextPainter(this.text, this.color, this.squareSize, this.reveal)
    : super(repaint: reveal?.progress);

  final String text;
  final Color color;
  final double squareSize;
  final PixelTextReveal? reveal;

  static const _shadow = Color(0xFF150B1C);

  late final List<Cell> _cells = [
    for (final (index, letter) in text.split('').indexed)
      for (final (row, bits) in (_font[letter] ?? const <int>[]).indexed)
        for (var column = 0; column < PixelText._glyphWidth; column++)
          if (bits >> (PixelText._glyphWidth - 1 - column) & 1 == 1)
            (
              column:
                  index * (PixelText._glyphWidth + PixelText._letterSpace) +
                  column,
              row: row,
            ),
  ];

  late final _squares = Squares(squareSize, [
    for (final cell in _cells) cell.topLeft(squareSize),
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    final top = ((size.height - PixelText._glyphHeight * squareSize) / 2)
        .floorToDouble();
    canvas
      ..save()
      ..translate(0, top);
    final reveal = this.reveal;
    if (reveal == null || reveal.progress.value >= 1) {
      _paintWithShadow(canvas, _squares, color);
    } else {
      _paintRevealed(canvas, reveal);
    }
    canvas.restore();
  }

  void _paintRevealed(Canvas canvas, PixelTextReveal reveal) {
    final shown = reveal.pattern.squaresAt(
      reveal.progress.value,
      squares: _cells,
      columns:
          text.length * (PixelText._glyphWidth + PixelText._letterSpace) -
          PixelText._letterSpace,
      rows: PixelText._glyphHeight,
      groupColumns: PixelText._glyphWidth + PixelText._letterSpace,
      isFromRight: reveal.isFromRight,
    );
    Squares squaresOf(RevealedSquareKind kind, int size) =>
        Squares(size * squareSize, [
          for (final square in shown)
            if (square.kind == kind && square.size == size)
              square.cell.topLeft(squareSize),
        ]);
    final sizes = {for (final square in shown) square.size};
    final lettersByColor = [
      for (final size in sizes) ...[
        (squaresOf(.settled, size), color),
        (squaresOf(.leading, size), reveal.leadingColor),
      ],
    ];
    // The beam lies under the letters, and has no shadow.
    squaresOf(.beam, 1).draw(canvas, reveal.beamColor);
    _paintShadows(canvas, [for (final (squares, _) in lettersByColor) squares]);
    for (final (squares, color) in lettersByColor) {
      squares.draw(canvas, color);
    }
  }

  void _paintWithShadow(Canvas canvas, Squares squares, Color color) {
    _paintShadows(canvas, [squares]);
    squares.draw(canvas, color);
  }

  // Paint every shadow before any letter, so that no shadow covers a letter.
  void _paintShadows(Canvas canvas, List<Squares> letters) {
    canvas
      ..save()
      ..translate(squareSize, squareSize);
    for (final squares in letters) {
      squares.draw(canvas, _shadow);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PixelTextPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.color != color ||
      oldDelegate.squareSize != squareSize ||
      oldDelegate.reveal != reveal;
}

extension on Cell {
  Offset topLeft(double squareSize) =>
      Offset(column * squareSize, row * squareSize);
}

/// Squares of [size], in logical pixels, drawn with one call.
class Squares {
  Squares(this.size, List<Offset> topLefts)
    : _centers = Float32List.fromList([
        for (final Offset(:dx, :dy) in topLefts) ...[
          dx + size / 2,
          dy + size / 2,
        ],
      ]);

  final double size;
  final Float32List _centers;

  void draw(Canvas canvas, Color color) => canvas.drawRawPoints(
    .points,
    _centers,
    Paint()
      ..color = color
      ..strokeWidth = size
      ..strokeCap = .square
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
