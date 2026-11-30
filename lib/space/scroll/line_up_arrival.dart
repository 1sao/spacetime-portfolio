import 'arrival.dart';
import 'scroll_script.dart';

/// The orbits start at an earlier time, and catch up with the shot's.
class LineUpArrival implements Arrival {
  const LineUpArrival();

  @override
  double get durationSeconds => 3.6;

  @override
  Shot shotAt(Shot shot, {required double remaining}) {
    final clocks = shot.clocks;
    return shot.copyWith(
      clocks: clocks.copyWith(
        extraOrbitTime: clocks.extraOrbitTime - remaining * _orbitTimeToLineUp,
      ),
    );
  }
}

const _orbitTimeToLineUp = 10.0;
