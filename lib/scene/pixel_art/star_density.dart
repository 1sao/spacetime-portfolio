import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:vector_math/vector_math_64.dart' show Vector3;

import 'sky_map.dart';

/// How many stars each part of the sky has, as a share of the average: an
/// image of six tiles in a row, one for each face of the cube that
/// `shaders/include/pixel_stars.glsl` places its stars on.
///
/// Red is the share over [maxShare], from 0 to 1.
abstract final class StarDensity {
  /// The most stars of a part of the sky, as a share of the average. A part
  /// with more gets this many.
  static const maxShare = 4.0;

  /// The power that each part's star light is raised to. Without it, the
  /// parts differ little: nine in ten have from 0.7 to 1.5 times the average.
  static const _contrast = 3;

  /// The texels across a tile, `densityCells` in
  /// `shaders/include/pixel_stars.glsl`.
  static const _cells = 32;

  /// [starLight] is the light of the stars in each cell of the sky.
  static Future<Image> imageOf(SkyMap starLight) {
    // Average over parts of about 10 degrees, so that the stars gather in
    // fields, and not around each bright star.
    final light = starLight
        .shrunk(starLight.cells ~/ _cells)
        .blurred(1)
        .blurred(1);
    final shares = Float64List(6 * _cells * _cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < _cells; y++) {
        for (var x = 0; x < _cells; x++) {
          shares[(face * _cells + y) * _cells + x] = math
              .pow(light.valueToward(_directionAt(face, x, y)), _contrast)
              .toDouble();
        }
      }
    }
    _normalize(shares);
    final pixels = Uint32List(6 * _cells * _cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < _cells; y++) {
        for (var x = 0; x < _cells; x++) {
          final share = shares[(face * _cells + y) * _cells + x];
          final red = (share / maxShare * 255).round();
          pixels[y * 6 * _cells + face * _cells + x] = 0xFF000000 | red;
        }
      }
    }
    final image = Completer<Image>();
    decodeImageFromPixels(
      pixels.buffer.asUint8List(),
      6 * _cells,
      _cells,
      PixelFormat.rgba8888,
      image.complete,
    );
    return image.future;
  }

  /// Divides [shares] by their average, up to [maxShare]. Cut at [maxShare],
  /// the average drops, so divide again.
  static void _normalize(Float64List shares) {
    for (var pass = 0; pass < 3; pass++) {
      final average = shares.reduce((a, b) => a + b) / shares.length;
      for (var i = 0; i < shares.length; i++) {
        shares[i] = math.min(shares[i] / average, maxShare);
      }
    }
  }

  /// The direction through the middle of a texel of [face], as `directionAt`
  /// in `shaders/include/pixel_stars.glsl` gives it.
  static Vector3 _directionAt(int face, int x, int y) {
    final (middle, across, up) = _faces[face];
    double slope(int texel) =>
        math.tan(((texel + 0.5) / _cells * 2 - 1) * math.pi / 4);
    return (middle + across * slope(x) + up * slope(y)).normalized();
  }

  /// `faceOf` in `shaders/include/pixel_stars.glsl`: each face's middle,
  /// across and up, by its index.
  static final _faces = <(Vector3, Vector3, Vector3)>[
    (Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)),
    (Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)),
    (Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)),
    (Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)),
    (Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)),
    (Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 1, 0)),
  ];
}
