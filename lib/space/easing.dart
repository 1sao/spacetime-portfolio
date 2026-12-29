import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart';

/// Slower than a smoothstep at both ends, and faster in the middle.
/// [progress] outside 0 to 1 clamps.
double easeInOutCubic(double progress) => _easeInOut(progress, power: 3);

/// Slower than [easeInOutCubic] at both ends, and faster in the middle.
/// [progress] outside 0 to 1 clamps.
double easeInOutQuint(double progress) => _easeInOut(progress, power: 5);

double _easeInOut(double progress, {required int power}) {
  final clamped = progress.clamp(0.0, 1.0);
  return clamped < 0.5
      ? math.pow(2 * clamped, power) / 2
      : 1 - math.pow(2 - 2 * clamped, power) / 2;
}

extension ApproachedDouble on double {
  /// This value after it moves toward [target] for [seconds]. Each
  /// [halfLifeSeconds], half of the gap that is left closes.
  double approached(
    double target, {
    required double seconds,
    required double halfLifeSeconds,
  }) => this + (target - this) * _closedFraction(seconds, halfLifeSeconds);
}

extension ApproachedVector2 on Vector2 {
  /// This position after it moves toward [target] for [seconds]. Each
  /// [halfLifeSeconds], half of the distance that is left closes.
  Vector2 approached(
    Vector2 target, {
    required double seconds,
    required double halfLifeSeconds,
  }) => this + (target - this) * _closedFraction(seconds, halfLifeSeconds);
}

double _closedFraction(double seconds, double halfLifeSeconds) =>
    1 - math.pow(0.5, seconds / halfLifeSeconds).toDouble();
