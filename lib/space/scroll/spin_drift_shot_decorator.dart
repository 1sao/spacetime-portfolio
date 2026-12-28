import 'package:flutter/foundation.dart';

import 'eased_motion_speed.dart';
import 'scroll_script.dart';
import 'shot_decorator.dart';

/// Spins the bodies and the hole slowly, but does not move the bodies along
/// their orbits. After a stop, the spin goes on from the angle it got to.
class SpinDriftShotDecorator implements ShotDecorator {
  SpinDriftShotDecorator({required ValueListenable<bool> isHeld})
    : _speed = EasedMotionSpeed(isHeld: isHeld);

  final EasedMotionSpeed _speed;

  var _spinTime = 0.0;

  @override
  ValueListenable<bool> get isTickNeeded => _speed.isMoving;

  @override
  void dispose() => _speed.dispose();

  @override
  Shot decorate(
    Shot shot, {
    required ScrollScript script,
    required double elapsedSeconds,
    required double secondsSinceLastFrame,
  }) {
    _speed.advance(seconds: secondsSinceLastFrame);
    _spinTime += _spinTimePerSecond * _speed.value * secondsSinceLastFrame;
    return shot.mapClocks((clocks) => clocks.advance(spinTime: _spinTime));
  }
}

const _spinTimePerSecond = 0.1;
