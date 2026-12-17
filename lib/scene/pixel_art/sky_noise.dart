import 'dart:math' as math;
import 'dart:typed_data';

import 'package:vector_math/vector_math_64.dart' show Vector3;

/// Smooth random values over the directions of the sky: value noise in three
/// dimensions, read on the sphere of directions. Each layer of the noise has
/// shapes half as large as the layer before, and half as strong.
class SkyNoise {
  factory SkyNoise({
    required int seed,
    required double largestShapeSize,
    required int layerCount,
  }) {
    final random = math.Random(seed);
    return SkyNoise._(
      largestShapeSize,
      layerCount,
      Uint8List.fromList([for (var i = 0; i < 256; i++) i]..shuffle(random)),
      Float64List.fromList([
        for (var i = 0; i < 256; i++) 2 * random.nextDouble() - 1,
      ]),
      Float64List.fromList([
        for (var i = 0; i < 3 * layerCount; i++) 256 * random.nextDouble(),
      ]),
    );
  }

  SkyNoise._(
    this.largestShapeSize,
    this.layerCount,
    this._permutation,
    this._randomValues,
    this._layerOffsets,
  );

  /// The distance between two random values of the first layer, in radians.
  /// The largest shapes are about this size.
  final double largestShapeSize;

  final int layerCount;

  final Uint8List _permutation;
  final Float64List _randomValues;

  /// Where each layer starts, so that the layers do not line up.
  final Float64List _layerOffsets;

  /// From -1 to 1, and mostly much nearer to 0. [direction] has a length of 1.
  double valueToward(Vector3 direction) {
    var (sum, strengths, strength) = (0.0, 0.0, 1.0);
    var scale = 1 / largestShapeSize;
    for (var layer = 0; layer < layerCount; layer++) {
      sum +=
          strength *
          _valueAt(
            direction.x * scale + _layerOffsets[3 * layer],
            direction.y * scale + _layerOffsets[3 * layer + 1],
            direction.z * scale + _layerOffsets[3 * layer + 2],
          );
      strengths += strength;
      strength /= 2;
      scale *= 2;
    }
    return sum / strengths;
  }

  /// The random values at the eight corners of the cube around a point,
  /// blended by how near the point is to each.
  double _valueAt(double x, double y, double z) {
    final left = x.floor();
    final bottom = y.floor();
    final back = z.floor();
    final across = _smoothed(x - left);
    final up = _smoothed(y - bottom);
    final deep = _smoothed(z - back);
    // Written out, because closures and records here make it about twice as
    // slow in JavaScript.
    final leftColumn = _permutation[left & 255];
    final rightColumn = _permutation[(left + 1) & 255];
    final (bottomRow, topRow) = (bottom & 255, (bottom + 1) & 255);
    final (backLayer, frontLayer) = (back & 255, (back + 1) & 255);
    return _lerp(
      _lerp(
        _lerp(
          _randomAt(leftColumn, bottomRow, backLayer),
          _randomAt(rightColumn, bottomRow, backLayer),
          across,
        ),
        _lerp(
          _randomAt(leftColumn, topRow, backLayer),
          _randomAt(rightColumn, topRow, backLayer),
          across,
        ),
        up,
      ),
      _lerp(
        _lerp(
          _randomAt(leftColumn, bottomRow, frontLayer),
          _randomAt(rightColumn, bottomRow, frontLayer),
          across,
        ),
        _lerp(
          _randomAt(leftColumn, topRow, frontLayer),
          _randomAt(rightColumn, topRow, frontLayer),
          across,
        ),
        up,
      ),
      deep,
    );
  }

  double _randomAt(int column, int row, int layer) =>
      _randomValues[_permutation[(_permutation[(column + row) & 255] + layer) &
          255]];

  static double _lerp(double from, double to, double share) =>
      from + (to - from) * share;

  /// A blend that starts and ends without a change of slope, so that the
  /// lattice of random values does not show.
  static double _smoothed(double share) =>
      share * share * share * (share * (share * 6 - 15) + 10);
}
