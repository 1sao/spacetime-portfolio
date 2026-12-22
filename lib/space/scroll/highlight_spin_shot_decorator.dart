import 'package:flutter/foundation.dart';

import '../../utils/combined_value.dart';
import '../easing.dart';
import '../system/body.dart';
import 'scroll_script.dart';
import 'shot_decorator.dart';

/// Spins the highlighted body. Once it is no longer highlighted, the body
/// slows down to its usual spin, and keeps the angle that it got to.
class HighlightSpinShotDecorator implements ShotDecorator {
  HighlightSpinShotDecorator({
    required this.highlightedBody,
    required this.isMotionReduced,
  });

  final ValueListenable<Body?> highlightedBody;
  final ValueListenable<bool> isMotionReduced;

  /// In rad per second. A body leaves this map once its spin stops.
  final _speeds = <Body, double>{};

  /// Kept after the spin stops, so that the body keeps its angle.
  final _ownSpinTimes = <Body, double>{};

  final _isAnySpinning = ValueNotifier(false);

  late final _bodyToSpin = combine2(
    highlightedBody,
    isMotionReduced,
    (highlightedBody, isMotionReduced) =>
        isMotionReduced ? null : highlightedBody,
  );

  @override
  late final CombinedValue<bool> isTickNeeded = combine2(
    _bodyToSpin,
    _isAnySpinning,
    (bodyToSpin, isAnySpinning) => bodyToSpin != null || isAnySpinning,
  );

  @override
  void dispose() {
    isTickNeeded.dispose();
    _bodyToSpin.dispose();
    _isAnySpinning.dispose();
  }

  @override
  Shot decorate(
    Shot shot, {
    required ScrollScript script,
    required double elapsedSeconds,
    required double secondsSinceLastFrame,
  }) {
    final bodyToSpin = _bodyToSpin.value;
    if (bodyToSpin != null) _speeds.putIfAbsent(bodyToSpin, () => 0);

    for (final body in _speeds.keys.toList()) {
      final isSlowing = body != bodyToSpin;
      final speed = _speeds[body]!.approached(
        isSlowing ? 0 : _highlightSpinSpeed,
        seconds: secondsSinceLastFrame,
        halfLifeSeconds: _speedHalfLifeSeconds,
      );
      final spinTimeSinceLastFrame =
          speed / body.spinRate * secondsSinceLastFrame;
      _ownSpinTimes.update(
        body,
        (spinTime) => spinTime + spinTimeSinceLastFrame,
        ifAbsent: () => spinTimeSinceLastFrame,
      );
      if (isSlowing && speed <= _sleepSpeed) {
        _speeds.remove(body);
      } else {
        _speeds[body] = speed;
      }
    }
    _isAnySpinning.value = _speeds.isNotEmpty;

    return shot.mapClocks((clocks) {
      for (final MapEntry(key: body, value: spinTime)
          in _ownSpinTimes.entries) {
        clocks = clocks.advanceOwnSpinTime(body, spinTime);
      }
      return clocks;
    });
  }
}

/// In rad per second.
const _highlightSpinSpeed = 0.8;

/// In rad per second. A spin at this speed or slower stops.
const _sleepSpeed = 0.01;

const _speedHalfLifeSeconds = 0.24;
