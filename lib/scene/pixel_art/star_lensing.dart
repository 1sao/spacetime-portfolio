import 'dart:math' as math;
import 'dart:typed_data';

import 'package:vector_math/vector_math_64.dart';

import '../../space/system/system.dart';
import '../render/hole/lensing_radius.dart';

/// Bends the sky for the stars, which are drawn without a shader, as the hole's
/// shader does for the clouds.
class StarLensing {
  StarLensing(this._pull);

  static const _samples = 128;

  /// In world units. Nearer the hole, its bright ring covers the sky.
  static const _minDistance = 3.8;

  /// `HoleLook.pull`.
  final double _pull;

  /// How far a ray turns toward the hole, in rad, for each sample of the
  /// distance at which it would pass the hole: from [_minDistance] to the edge
  /// of the lensing sphere.
  late final List<double> _turns = [
    for (var i = 0; i < _samples; i++) _turnOf(_distanceOf(i.toDouble())),
  ];

  static double _distanceOf(double sample) =>
      _minDistance + (lensingRadius - _minDistance) * (sample + 0.5) / _samples;

  /// The same march as in `shaders/hole_textures.frag`, for a ray that would
  /// pass the hole at [distance], in world units.
  double _turnOf(double distance) {
    const unit = holeDiskOuterRadius / 1.79;
    const step = 0.02;
    final sphere = lensingRadius / unit;
    final b = distance / unit;
    double smoothstep(double from, double to, double value) {
      final t = ((value - from) / (to - from)).clamp(0.0, 1.0);
      return t * t * (3 - 2 * t);
    }

    var (x, y) = (-math.sqrt(sphere * sphere - b * b), b);
    var (dx, dy) = (1.0, 0.0);
    var speed = 1.0;
    var turn = 0.0;
    for (var i = 0; i < 2000; i++) {
      x += dx * step * speed;
      y += dy * step * speed;
      final r = math.sqrt(x * x + y * y);
      final pull = _pull * smoothstep(sphere, 0.5 * sphere, r) / (r * r * r);
      final (nextDx, nextDy) = (dx - x * pull, dy - y * pull);
      turn += math.atan2(dy * nextDx - dx * nextDy, dx * nextDx + dy * nextDy);
      (dx, dy) = (nextDx, nextDy);
      speed = smoothstep(0, 2 / 3, r - 0.1);
      if (speed <= 0 || (r > sphere && x * dx + y * dy > 0)) break;
    }
    return turn;
  }

  /// The lens as [camera] sees it. Null from inside the lensing sphere, where
  /// the shader bends nothing.
  Lens? seenFrom(Vector3 camera) {
    final distance = camera.length;
    if (distance <= lensingRadius) return null;
    final imageAngles = Float64List(_samples);
    final trueAngles = Float64List(_samples);
    for (var i = 0; i < _samples; i++) {
      imageAngles[i] = math.asin(_distanceOf(i.toDouble()) / distance);
      trueAngles[i] = imageAngles[i] - _turns[i];
    }
    return Lens._(
      toHole: -camera / distance,
      reach: math.asin(lensingRadius / distance),
      imageAngles: imageAngles,
      trueAngles: trueAngles,
    );
  }
}

/// How the hole changes the sky for one place of the camera.
///
/// Each star near the hole has two images: one on its own side of the hole, and
/// a smaller one on the other side.
class Lens {
  Lens._({
    required this.toHole,
    required this.reach,
    required this._imageAngles,
    required this._trueAngles,
  });

  /// From the camera, of length 1.
  final Vector3 toHole;

  /// The angle from the hole, in rad, past which the sky is not bent.
  final double reach;

  final Float64List _imageAngles;

  /// Where a ray at each of [_imageAngles] goes after its turn. Below 0 is on
  /// the other side of the hole.
  final Float64List _trueAngles;

  /// The farthest from the hole, in rad, that a star with an image in the lens
  /// can be.
  late final double trueReach = math.max(reach, -_trueAngles.first);

  /// The angle from the hole at which a star shows that is at [trueAngle] from
  /// it, and how much the lens stretches the star away from the hole. Null if
  /// the image is behind the hole's bright ring.
  ({double angle, double stretch})? imageAt(double trueAngle) {
    if (trueAngle >= reach) return (angle: trueAngle, stretch: 1);
    var (low, high) = (0, _trueAngles.length - 1);
    if (trueAngle <= _trueAngles[low]) return null;
    if (trueAngle >= _trueAngles[high]) return (angle: trueAngle, stretch: 1);
    while (high - low > 1) {
      final middle = (low + high) ~/ 2;
      if (_trueAngles[middle] <= trueAngle) {
        low = middle;
      } else {
        high = middle;
      }
    }
    final stretch =
        (_imageAngles[high] - _imageAngles[low]) /
        (_trueAngles[high] - _trueAngles[low]);
    return (
      angle: _imageAngles[low] + (trueAngle - _trueAngles[low]) * stretch,
      stretch: stretch,
    );
  }
}
