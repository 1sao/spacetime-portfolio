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

  static const _dither = Dither.bayer4;

  /// One tile for each number of pixels that still show: none to all.
  final List<Image> _masks;

  static Future<Dissolve> compute() async {
    final thresholds = _dither.thresholds;
    return Dissolve._([
      for (var shown = 0; shown <= thresholds.length; shown++)
        await _image(
          Uint32List.fromList([
            for (final threshold in thresholds)
              threshold * thresholds.length < shown ? 0xFFFFFFFF : 0,
          ]),
        ),
    ]);
  }

  static Future<Image> _image(Uint32List pixels) {
    final image = Completer<Image>();
    decodeImageFromPixels(
      pixels.buffer.asUint8List(),
      _dither.size,
      _dither.size,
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
