import '../camera/camera_turn.dart';
import 'arrival.dart';
import 'scroll_script.dart';

/// The camera starts part of a turn around its target, above the shot's view
/// and rolled, and swings level into the shot's view.
class SwingInArrival implements Arrival {
  const SwingInArrival();

  @override
  double get durationSeconds => 2.8;

  @override
  Shot shotAt(Shot shot, {required double remaining}) => shot.copyWith(
    cameraAt: (orbitTime) => shot
        .cameraAt(orbitTime)
        .turnedAboutTarget(
          CameraTurn(
            azimuth: remaining * _startAzimuth,
            elevation: remaining * _startElevation,
          ),
        )
        .rolledBy(remaining * _startRoll),
  );
}

/// In rad, from the shot's view.
const _startAzimuth = 1.1;
const _startElevation = 0.35;
const _startRoll = -0.4;
