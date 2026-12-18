import 'arrival.dart';
import 'scroll_script.dart';

/// The camera starts farther from its target, zoomed in so that the target
/// keeps its size, and moves in as it zooms out. The hole stays as it is
/// while the sky behind it opens out.
class DollyZoomArrival implements Arrival {
  const DollyZoomArrival();

  @override
  double get durationSeconds => 3.2;

  @override
  Shot shotAt(Shot shot, {required double remaining}) => shot.copyWith(
    cameraAt: (orbitTime) => shot
        .cameraAt(orbitTime)
        .dollyZoomedBy(1 + remaining * (_startFactor - 1)),
  );
}

/// How many times farther from its target the camera starts, and how many
/// times its focal length.
const _startFactor = 3.0;
