import 'package:flutter/foundation.dart';

import 'arrival.dart';
import 'scroll_script.dart';

/// The camera starts with its view above the shot's, and tilts down to it.
class TiltDownArrival implements Arrival {
  const TiltDownArrival({required this.move});

  /// How far the whole tilt moves the camera's target up the screen, in
  /// logical pixels.
  final ValueListenable<double> move;

  @override
  double get durationSeconds => 2.8;

  @override
  Shot shotAt(Shot shot, {required double remaining}) => shot.mapCamera(
    (camera) =>
        camera.turnedUp(remaining * camera.angleToMoveTargetBy(move.value)),
  );
}
