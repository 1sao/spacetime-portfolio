/// The scene's two clocks, orbit time and spin time, from the terms that
/// add up to them.
class Clocks {
  const Clocks({
    this.scrollTime = 0,
    this.extraOrbitTime = 0,
    this.extraSpinTime = 0,
  });

  final double scrollTime;

  /// Orbit time on top of [scrollTime]. It adds no spin.
  final double extraOrbitTime;

  /// Spin time on top of what [scrollTime] adds.
  /// It spins the bodies, but does not move them.
  final double extraSpinTime;

  double get orbitTime => scrollTime + extraOrbitTime;

  double get spinTime => _spinPerScrollTime * scrollTime + extraSpinTime;

  Clocks copyWith({
    double? scrollTime,
    double? extraOrbitTime,
    double? extraSpinTime,
  }) => Clocks(
    scrollTime: scrollTime ?? this.scrollTime,
    extraOrbitTime: extraOrbitTime ?? this.extraOrbitTime,
    extraSpinTime: extraSpinTime ?? this.extraSpinTime,
  );
}

/// Bodies turn faster than they orbit, so a short scroll shows them turn.
const _spinPerScrollTime = 2.0;

/// Time added to the spin, but not to the orbit.
/// Spins the body while keeping it in the same place.
class SpinDrift {
  double get value => _value;
  var _value = 0.0;

  void advance(double seconds) => _value += _spinDriftPerSecond * seconds;
}

const _spinDriftPerSecond = 0.1;
