import 'arrival.dart';
import 'scroll_script.dart';

/// The camera moves along its line of sight and zooms against the move, so
/// that the target keeps its size while the depth around it changes.
class DollyZoomArrival implements Arrival {
  /// The camera starts farther, zoomed in, and moves in. The sky behind the
  /// hole opens out.
  const DollyZoomArrival() : _startFactor = 3;

  /// The camera starts nearer, zoomed out, and moves back. The sky behind
  /// the hole closes in.
  const DollyZoomArrival.reverse() : _startFactor = 0.4;

  /// How many times its distance from its target the camera starts at, and
  /// how many times its focal length.
  final double _startFactor;

  @override
  double get durationSeconds => 3.2;

  @override
  Shot shotAt(Shot shot, {required double remaining}) => shot.copyWith(
    cameraAt: (orbitTime) => shot
        .cameraAt(orbitTime)
        .dollyZoomedBy(1 + remaining * (_startFactor - 1)),
  );
}
