import 'package:flutter/foundation.dart';

import '../../utils/combined_value.dart';
import '../system/system.dart';
import 'eased_motion_speed.dart';
import 'scroll_script.dart';
import 'shot_decorator.dart';

/// Spins the bodies and the hole slowly, but does not move the bodies along
/// their orbits. After a stop, the spin goes on from the angle it got to.
class SpinDriftShotDecorator implements ShotDecorator {
  SpinDriftShotDecorator({
    required ValueListenable<bool> areBodiesHeld,
    required ValueListenable<bool> isHoleHeld,
  }) : _bodySpeed = EasedMotionSpeed(isHeld: areBodiesHeld),
       _holeSpeed = EasedMotionSpeed(isHeld: isHoleHeld);

  final EasedMotionSpeed _bodySpeed;
  final EasedMotionSpeed _holeSpeed;

  var _bodySpinTime = 0.0;
  var _holeSpinTime = 0.0;

  @override
  late final CombinedValue<bool> isTickNeeded = combine2(
    _bodySpeed.isMoving,
    _holeSpeed.isMoving,
    (areBodiesMoving, isHoleMoving) => areBodiesMoving || isHoleMoving,
  );

  @override
  void dispose() {
    isTickNeeded.dispose();
    _bodySpeed.dispose();
    _holeSpeed.dispose();
  }

  @override
  Shot decorate(
    Shot shot, {
    required ScrollScript script,
    required double elapsedSeconds,
    required double secondsSinceLastFrame,
  }) {
    _bodySpeed.advance(seconds: secondsSinceLastFrame);
    _holeSpeed.advance(seconds: secondsSinceLastFrame);
    _bodySpinTime +=
        _bodySpinTimePerSecond * _bodySpeed.value * secondsSinceLastFrame;
    _holeSpinTime +=
        _holeSpinTimePerSecond * _holeSpeed.value * secondsSinceLastFrame;

    return shot.mapClocks(
      (clocks) => clocks.advance(
        bodySpinTime: _bodySpinTime,
        holeSpinTime: _holeSpinTime,
      ),
    );
  }
}

const _bodySpinTimePerSecond = 0.1;

/// This turns the disk by 0.2 rad each second.
const _holeSpinTimePerSecond = 0.2 / holeDiskSpinRate;
