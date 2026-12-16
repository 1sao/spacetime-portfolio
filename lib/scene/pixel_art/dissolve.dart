import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/widgets.dart' show Matrix4;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pixel_art.dart';

final hasDissolveProvider = Provider<bool>(
  (ref) => ref.watch(
    pixelArtProvider.select((pixelArt) => pixelArt?.hasDissolve ?? false),
  ),
);

/// Fades a frame out pixel by pixel, in the order of a Bayer matrix. An opacity
/// would mix the colors of two frames, and the mixed ones are not in any
/// palette.
class Dissolve {
  const Dissolve._(this._masks);

  /// The art pixels across one tile.
  static const _tileSize = 4;

  /// One tile for each number of pixels that still show: none to all.
  final List<Image> _masks;

  static Future<Dissolve> compute() async {
    const pixels = _tileSize * _tileSize;
    return Dissolve._([
      for (var shown = 0; shown <= pixels; shown++)
        await _image(
          Uint32List.fromList([
            for (var y = 0; y < _tileSize; y++)
              for (var x = 0; x < _tileSize; x++)
                _bayer(x, y, _tileSize) < shown ? 0xFFFFFFFF : 0,
          ]),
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

  static Future<Image> _image(Uint32List pixels) {
    final image = Completer<Image>();
    decodeImageFromPixels(
      pixels.buffer.asUint8List(),
      _tileSize,
      _tileSize,
      PixelFormat.rgba8888,
      image.complete,
    );
    return image.future;
  }

  /// Leaves [opacity] of the pixels of the current layer. [artPixel] is the
  /// size of an art pixel on [canvas].
  void apply(Canvas canvas, double opacity, {required double artPixel}) {
    final mask = _masks[(opacity * (_masks.length - 1)).round()];
    canvas.drawPaint(
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ImageShader(
          mask,
          TileMode.repeated,
          TileMode.repeated,
          Matrix4.diagonal3Values(artPixel, artPixel, 1).storage,
          filterQuality: FilterQuality.none,
        ),
    );
  }

  void dispose() {
    for (final mask in _masks) {
      mask.dispose();
    }
  }
}
