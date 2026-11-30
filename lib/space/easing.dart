import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart';

/// Slower than a smoothstep at both ends, and faster in the middle.
/// [progress] outside 0 to 1 clamps.
double easeInOutCubic(double progress) {
  final clamped = progress.clamp(0.0, 1.0);
  if (clamped < 0.5) return 4 * clamped * clamped * clamped;
  final fromEnd = 2 - 2 * clamped;
  return 1 - fromEnd * fromEnd * fromEnd / 2;
}

/// Fast at the start, and slower toward the end. [progress] outside 0 to 1
/// clamps.
double easeOutCubic(double progress) {
  final fromEnd = 1 - progress.clamp(0.0, 1.0);
  return 1 - fromEnd * fromEnd * fromEnd;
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
