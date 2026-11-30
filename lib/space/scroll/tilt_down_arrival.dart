import 'package:flutter/foundation.dart';

import '../camera/camera.dart';
import 'arrival.dart';
import 'scroll_script.dart';

/// The camera starts with its view above the shot's, and tilts down to it.
class TiltDownArrival implements Arrival {
  const TiltDownArrival(this.screen);

  final ValueListenable<Screen> screen;

  @override
  double get durationSeconds => 2.4;

  @override
  Shot shotAt(Shot shot, {required double remaining}) => shot.copyWith(
    cameraAt: (orbitTime) {
      final camera = shot.cameraAt(orbitTime);
      final remainingMove =
          remaining * _moveInScreenHeights * screen.value.height;
      return camera.turnedUp(camera.angleToMoveTargetBy(remainingMove));
    },
  );
}

/// How far the picture moves up the screen during the tilt. A shorter move
/// can start with part of a phone's column of bodies in view.
const _moveInScreenHeights = 2.5;
