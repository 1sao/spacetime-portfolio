import '../camera/camera.dart';
import '../camera/camera_turn.dart';
import '../clocks.dart';
import '../range.dart';
import '../scene_softness.dart';
import '../station/station.dart';

/// Which station the page shows at each scroll offset.
class ScrollScript {
  /// The page shows each of [stations] while it scrolls through its
  /// [stationOffsets]. Each station's offsets start where the ones before
  /// them end.
  factory ScrollScript({
    required List<Station> stations,
    required List<Range> stationOffsets,
  }) {
    assert(stationOffsets.length == stations.length);
    return ScrollScript._(
      List.unmodifiable([
        for (final (index, offsets) in stationOffsets.indexed)
          PositionedStation(
            stations[index],
            scrollOffsets: offsets,
            scrollTime: index * _scrollTimePerStation,
          ),
      ]),
    );
  }

  /// Shows [station] at every scroll offset, with the scroll time at 0.
  ScrollScript.showing(Station station)
    : stations = List.unmodifiable([
        PositionedStation(
          station,
          scrollOffsets: const Range(0, 0),
          scrollTime: 0,
        ),
      ]);

  ScrollScript._(this.stations);

  /// The index of the Landing's station in [stations].
  static const landingIndex = 0;

  /// In page order.
  final List<PositionedStation> stations;

  /// The index of the station in [stations] that shows at [scrollOffset].
  int stationIndexAt(double scrollOffset) {
    final index = stations.indexWhere(
      (station) => scrollOffset <= station.scrollOffsets.end,
    );
    return index == -1 ? stations.length - 1 : index;
  }

  Shot shotAt(double scrollOffset, {required double spinDrift}) {
    final station = stations[stationIndexAt(scrollOffset)];
    return Shot(
      clocks: Clocks(scrollTime: station.scrollTime)
          .advance(spinTime: spinDrift),
      station: station,
      cameraAt: (orbitTime) => station.cameraAt(scrollOffset, orbitTime),
    );
  }

  /// The largest scroll offset of the Landing's station.
  double get landingEndScrollOffset => stations.length == 1
      ? double.infinity
      : stations[landingIndex].scrollOffsets.end;

  /// How far [scrollTime] is from the Landing's scroll time to the first
  /// section's: 0 is at the Landing, 1 is at the first section or past it.
  /// A script with only the Landing gives 0.
  double landingDepartureFractionAt(double scrollTime) {
    if (stations.length == 1) return 0;
    return Range(
      stations[landingIndex].scrollTime,
      stations[landingIndex + 1].scrollTime,
    ).fractionAt(scrollTime);
  }
}

/// What the scene shows at one moment: the clocks, the station, and the
/// camera.
class Shot {
  Shot({
    required this.clocks,
    required this.station,
    required this._cameraAt,
    this.outgoingShot,
    this.softness = SceneSoftness.sharp,
  });

  final Clocks clocks;

  /// The station that the shot shows, or is on its way to.
  final PositionedStation station;

  final Camera Function(double orbitTime) _cameraAt;

  /// The shot that fades into this one, and how much of it still shows,
  /// from 0 to 1. Null outside a crossfade.
  final ({Shot shot, double opacity})? outgoingShot;

  final SceneSoftness softness;

  late final Camera camera = _cameraAt(clocks.orbitTime);

  Camera cameraAt(double orbitTime) =>
      orbitTime == clocks.orbitTime ? camera : _cameraAt(orbitTime);

  Shot turnedBy(CameraTurn turn) {
    if (turn == CameraTurn.none) return this;
    return copyWith(
      cameraAt: (orbitTime) => cameraAt(orbitTime).turnedAboutTarget(turn),
      outgoingShot: switch (outgoingShot) {
        (:final shot, :final opacity) => (
          shot: shot.turnedBy(turn),
          opacity: opacity,
        ),
        null => null,
      },
    );
  }

  /// Applies [change] to this shot's clocks and to [outgoingShot]'s.
  Shot mapClocks(Clocks Function(Clocks clocks) change) => copyWith(
    clocks: change(clocks),
    outgoingShot: switch (outgoingShot) {
      (:final shot, :final opacity) => (
        shot: shot.mapClocks(change),
        opacity: opacity,
      ),
      null => null,
    },
  );

  Shot copyWith({
    Clocks? clocks,
    PositionedStation? station,
    Camera Function(double orbitTime)? cameraAt,
    ({Shot shot, double opacity})? outgoingShot,
    SceneSoftness? softness,
  }) => Shot(
    clocks: clocks ?? this.clocks,
    station: station ?? this.station,
    cameraAt: cameraAt ?? _cameraAt,
    outgoingShot: outgoingShot ?? this.outgoingShot,
    softness: softness ?? this.softness,
  );
}

/// A [Station] positioned on the page at [scrollOffsets].
final class PositionedStation {
  const PositionedStation(
    this._station, {
    required this.scrollOffsets,
    required this.scrollTime,
  });

  final Station _station;
  final Range scrollOffsets;

  /// Where the bodies are in their orbits while the page shows this station.
  final double scrollTime;

  bool get isLanding => _station is LandingStation;

  Camera cameraAt(double scrollOffset, double orbitTime) =>
      _station.cameraAt(orbitTime, scrollOffset: scrollOffset);
}

/// Each station's scroll time is this much more than the one above it.
const _scrollTimePerStation = 3.3;
