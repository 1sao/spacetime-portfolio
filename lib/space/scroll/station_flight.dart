import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart' show mix;

import 'camera_route.dart';
import 'scroll_script.dart';
import 'station_view.dart';

/// The camera flies from the station at [fromIndex] to the one at
/// [toIndex], along one path. It turns back if the visitor does, and slows
/// down first.
final class StationFlight implements StationTransition {
  StationFlight({required this.fromIndex, required this.toIndex})
    : _startProgress = 0,
      _startSpeed = 0;

  StationFlight._turned({
    required this.fromIndex,
    required this.toIndex,
    required this._startProgress,
    required this._startSpeed,
  });

  final int fromIndex;
  final int toIndex;

  /// How far along the path the camera starts: 0 at the station at
  /// [fromIndex], 1 at the station at [toIndex].
  final double _startProgress;

  /// How fast the progress changes at the start. At 1, the camera would
  /// cover the whole path in one second.
  final double _startSpeed;

  double _elapsedSeconds = 0;

  @override
  bool get canChange => true;

  @override
  bool canEndAt(int index) => index == fromIndex || index == toIndex;

  @override
  StationView next(int targetIndex, double seconds) {
    if (targetIndex == fromIndex) {
      return _turnedBack().next(targetIndex, seconds);
    }
    _elapsedSeconds += seconds;
    if (_elapsedSeconds < _flightSeconds) return this;
    return StillView(toIndex);
  }

  /// A flight back to the station at [fromIndex], from where the camera is
  /// now and at its speed now.
  StationFlight _turnedBack() {
    final (:progress, :speed) = _motion;
    return StationFlight._turned(
      fromIndex: toIndex,
      toIndex: fromIndex,
      startProgress: 1 - progress,
      startSpeed: -speed,
    );
  }

  /// A cubic Hermite curve: from [_startProgress] at [_startSpeed] to 1 at
  /// rest.
  ({double progress, double speed}) get _motion {
    final timeFraction = _elapsedSeconds / _flightSeconds;
    final startSpeedPerFlight = _startSpeed * _flightSeconds;

    final ease = timeFraction * timeFraction * (3 - 2 * timeFraction);
    final easeSlope = 6 * timeFraction * (1 - timeFraction);
    final fadingStart = timeFraction * (1 - timeFraction) * (1 - timeFraction);
    final fadingStartSlope = (1 - timeFraction) * (1 - 3 * timeFraction);

    return (
      progress:
          mix(_startProgress, 1, ease) + startSpeedPerFlight * fadingStart,
      speed:
          ((1 - _startProgress) * easeSlope +
              startSpeedPerFlight * fadingStartSlope) /
          _flightSeconds,
    );
  }

  @override
  Shot shot(Shot pageShot, ScrollScript script, double pageOffset) {
    final from = script.stations[fromIndex];
    final to = script.stations[toIndex];
    final progress = _motion.progress;
    // The same for a flight and the flight back, so that both pass the hole
    // on the same side.
    final departureTime = math.min(from.scrollTime, to.scrollTime);
    return pageShot.copyWith(
      clocks: pageShot.clocks.withScrollTime(
        mix(from.scrollTime, to.scrollTime, progress),
      ),
      station: to,
      cameraAt: (orbitTime) => mixCameras(
        from.cameraAt(pageOffset, orbitTime),
        to.cameraAt(pageOffset, orbitTime),
        progress,
        const CameraRoute.aroundTheHole(),
        fromAtDeparture: from.cameraAt(pageOffset, departureTime),
        toAtDeparture: to.cameraAt(pageOffset, departureTime),
      ),
    );
  }
}

const _flightSeconds = 1.8;
