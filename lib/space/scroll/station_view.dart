import 'scroll_script.dart';

/// What the scene shows of the stations at one frame: a still view of one
/// station, or a transition between stations. A station's index is its
/// station's index in [ScrollScript.stations].
abstract interface class StationView {
  /// Whether this view shows the station at [index], or can end there by
  /// itself.
  bool canEndAt(int index);

  /// [pageShot] is the shot that the page gives at [pageOffset].
  Shot shot(Shot pageShot, ScrollScript script, double pageOffset);
}

/// The scene stays still at the station at [index].
final class StillView implements StationView {
  const StillView(this.index);

  final int index;

  @override
  bool canEndAt(int index) => index == this.index;

  @override
  Shot shot(Shot pageShot, ScrollScript script, double pageOffset) {
    final station = script.stations[index];
    return pageShot.copyWith(
      clocks: pageShot.clocks.withScrollTime(station.scrollTime),
      station: station,
      cameraAt: (orbitTime) => station.cameraAt(pageOffset, orbitTime),
    );
  }
}

/// A change from one view to a station, over a short time.
abstract interface class StationTransition implements StationView {
  /// Whether a new transition can start from this one.
  bool get canChange;

  /// Returns this transition [seconds] later. It goes to the station at
  /// [targetIndex]. When it ends, returns the view that it ends on.
  StationView next(int targetIndex, double seconds);
}

/// The page's station changes to the one at [toIndex], while the scene
/// shows [from].
typedef StationChange = ({StationView from, int toIndex, bool isMotionReduced});

extension LandingChecks on StationChange {
  bool get isFromStillLanding => switch (from) {
    StillView(index: ScrollScript.landingIndex) => true,
    _ => false,
  };

  bool get isToLanding => toIndex == ScrollScript.landingIndex;
}

/// The transition for [StationChange].
typedef StationTransitionFor = StationTransition Function(StationChange change);
