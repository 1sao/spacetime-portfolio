import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../combined_value.dart';
import '../easing.dart';
import 'arrival.dart';
import 'scroll_script.dart';
import 'shot_decorator.dart';

/// Plays an [Arrival] once, when the scene is shown. It starts only on the
/// Landing.
class ArrivalShotDecorator implements ShotDecorator {
  ArrivalShotDecorator(
    this.arrival, {
    required this.isSceneShown,
    required this.isMotionReduced,
  });

  final Arrival arrival;
  final ValueListenable<bool> isSceneShown;
  final ValueListenable<bool> isMotionReduced;

  /// From 0 to 1. At 1, the arrival is over or skipped.
  final _progress = ValueNotifier(0.0);

  var _hasStarted = false;

  /// Whether the arrival is over or skipped.
  late final CombinedValue<bool> isOver = _progress.map(
    (progress) => progress == 1,
  );

  @override
  late final CombinedValue<bool> isTickNeeded = combine2(
    isSceneShown,
    _progress,
    (isSceneShown, progress) => isSceneShown && progress < 1,
  );

  @override
  void dispose() {
    isTickNeeded.dispose();
    isOver.dispose();
    _progress.dispose();
  }

  @override
  Shot decorate(
    Shot shot, {
    required ScrollScript script,
    required double elapsedSeconds,
    required double secondsSinceLastFrame,
  }) {
    if (_isSkippedAt(shot.station)) _progress.value = 1;
    if (isSceneShown.value) {
      // The time since the last frame includes the scene's first frame,
      // which can take seconds.
      if (_hasStarted) _advance(secondsSinceLastFrame);
      _hasStarted = true;
    }
    if (isOver.value) return shot;
    return arrival.shotAt(shot, remaining: 1 - easeOutCubic(_progress.value));
  }

  bool _isSkippedAt(PositionedStation station) =>
      isMotionReduced.value || (!_hasStarted && !station.isLanding);

  void _advance(double seconds) {
    final step = seconds / arrival.durationSeconds;
    _progress.value = math.min(1, _progress.value + step);
  }
}
