import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart';

import '../../space/system/system.dart';
import '../render/hole/lensing_radius.dart';

/// Where the hole makes a star show: the shader bends the sky, and the stars
/// are drawn without a shader.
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

  /// The direction from [camera] in which a star in [direction] shows. Null if
  /// it is behind the hole or its bright ring.
  Vector3? imageOf(Vector3 direction, {required Vector3 camera}) {
    final distance = camera.length;
    if (distance <= lensingRadius) return direction;
    final toHole = -camera / distance;
    final cosine = direction.dot(toHole);
    final angle = math.acos(cosine.clamp(-1.0, 1.0));
    if (angle >= math.asin(lensingRadius / distance)) return direction;
    final imageAngle = _angleFrom(angle, distance);
    if (imageAngle == null) return null;
    final across = (direction - toHole * cosine).normalized();
    return toHole * math.cos(imageAngle) + across * math.sin(imageAngle);
  }

  /// The angle from the hole at which a ray leaves the camera, so that after
  /// its turn it goes at [angle] from the hole. Null if it passes too near.
  double? _angleFrom(double angle, double cameraDistance) {
    double start(double sample) =>
        math.asin(_distanceOf(sample) / cameraDistance);
    double end(int sample) => start(sample.toDouble()) - _turns[sample];
    var (low, high) = (0, _samples - 1);
    if (angle <= end(low)) return null;
    while (high - low > 1) {
      final middle = (low + high) ~/ 2;
      if (end(middle) <= angle) {
        low = middle;
      } else {
        high = middle;
      }
    }
    final share = (angle - end(low)) / (end(high) - end(low));
    return start(low + share);
  }
}
