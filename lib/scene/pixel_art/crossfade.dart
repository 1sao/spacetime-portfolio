import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/widgets.dart' show Matrix4;

import '../render/shader/blank_image.dart';
import '../render/shader/image_of_pixels.dart';

/// Fades a frame out pixel by pixel, in the order of a Bayer matrix. An opacity
/// would mix the colors of two frames, and the mixed colors are not art
/// colors.
class Crossfade {
  const Crossfade._(this._masks);

  /// A crossfade that shows all of the outgoing frame until the crossfade ends,
  /// for tests that do not check the crossfade.
  Crossfade.blank() : this._([blankImage()]);

  /// The art pixels across one tile.
  static const _tileSize = 4;

  /// One tile for each number of pixels that still show: none to all.
  final List<Image> _masks;

  static Future<Crossfade> compute() async {
    const pixels = _tileSize * _tileSize;
    return Crossfade._([
      for (var shown = 0; shown <= pixels; shown++)
        await imageOfPixels(
          Uint32List.fromList([
            for (var y = 0; y < _tileSize; y++)
              for (var x = 0; x < _tileSize; x++)
                _bayer(x, y, _tileSize) < shown ? 0xFFFFFFFF : 0,
          ]),
          width: _tileSize,
          height: _tileSize,
        ),
    ]);
  }

  /// The place of a pixel in the order in which a Bayer matrix fills its tile.
  static int _bayer(int x, int y, int size) {
    if (size == 1) return 0;
    final half = size ~/ 2;
    final quarter = switch ((x % 2, y % 2)) {
      (0, 0) => 0,
      (1, 0) => 2,
      (0, _) => 3,
      _ => 1,
    };
    return quarter * half * half + _bayer(x ~/ 2, y ~/ 2, half);
  }

  /// Leaves [opacity] of the pixels of the current layer. [artPixel] is the
  /// size of an art pixel on [canvas].
  void apply(Canvas canvas, double opacity, {required double artPixel}) {
    final mask = _masks[(opacity * (_masks.length - 1)).round()];
    canvas.drawPaint(
      Paint()
        ..blendMode = .dstIn
        ..shader = ImageShader(
          mask,
          .repeated,
          .repeated,
          Matrix4.diagonal3Values(artPixel, artPixel, 1).storage,
          filterQuality: .none,
        ),
    );
  }

  void dispose() {
    for (final mask in _masks) {
      mask.dispose();
    }
  }
}
