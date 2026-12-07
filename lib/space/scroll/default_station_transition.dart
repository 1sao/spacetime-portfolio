import 'station_crossfade.dart';
import 'station_flight.dart';
import 'station_view.dart';

/// [StationFlight] from the Landing, [StationCrossfade] otherwise.
StationTransition defaultStationTransition(StationChange change) {
  final (:from, :toIndex, :isMotionReduced) = change;

  final isLandingTransition = change.isFromStillLanding || change.isToLanding;

  if (from case StillView(:final index)
      when isLandingTransition && !isMotionReduced) {
    return StationFlight(fromIndex: index, toIndex: toIndex);
  }
  return StationCrossfade(from: from, toIndex: toIndex);
}
