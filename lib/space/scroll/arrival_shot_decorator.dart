import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../utils/combined_value.dart';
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

  bool get _isOver => _progress.value == 1;

  @override
  late final CombinedValue<bool> isTickNeeded = combine2(
    isSceneShown,
    _progress,
    (isSceneShown, progress) => isSceneShown && progress < 1,
  );

  @override
  void dispose() {
    isTickNeeded.dispose();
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
      // Start at the first tick, but do not count its time, because it
      // includes the scene's first frame, which can take seconds.
      if (_hasStarted) _advance(secondsSinceLastFrame);
      if (secondsSinceLastFrame > 0) _hasStarted = true;
    }
    if (_isOver) return shot;
    return arrival.shotAt(shot, remaining: 1 - easeInOutCubic(_progress.value));
  }

  bool _isSkippedAt(PositionedStation station) =>
      isMotionReduced.value || (!_hasStarted && !station.isLanding);

  void _advance(double seconds) {
    final step = seconds / arrival.durationSeconds;
    _progress.value = math.min(1, _progress.value + step);
  }
}
