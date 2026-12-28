import '../system/system.dart';
import 'arrival.dart';
import 'scroll_script.dart';

/// The orbits and the hole's spin start at an earlier time, and catch up with
/// the shot's.
class LineUpArrival implements Arrival {
  const LineUpArrival();

  @override
  double get durationSeconds => 3.6;

  @override
  Shot shotAt(Shot shot, {required double remaining}) => shot.copyWith(
    clocks: shot.clocks.advance(
      orbitTime: -remaining * _orbitTimeToLineUp,
      holeSpinTime: -remaining * _holeSpinTimeToLineUp,
    ),
  );
}

const _orbitTimeToLineUp = 10.0;

/// Turns the disk by 12 rad during the arrival.
const _holeSpinTimeToLineUp = 12 / holeDiskSpinRate;
