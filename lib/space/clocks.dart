import 'system/body.dart';

/// The scene's two clocks, orbit time and spin time, from the terms that
/// add up to them. A body can spin ahead of the shared spin time.
class Clocks {
  const Clocks({required this.scrollTime})
    : _extraOrbitTime = 0,
      _extraSpinTime = 0,
      _ownSpinTimes = const {};

  const Clocks._(
    this.scrollTime,
    this._extraOrbitTime,
    this._extraSpinTime,
    this._ownSpinTimes,
  );

  final double scrollTime;

  /// Orbit time on top of [scrollTime]. It adds no spin.
  final double _extraOrbitTime;

  /// Spin time on top of what [scrollTime] adds.
  /// It spins the bodies, but does not move them.
  final double _extraSpinTime;

  final Map<Body, double> _ownSpinTimes;

  double get orbitTime => scrollTime + _extraOrbitTime;

  double get holeSpinTime => _sharedSpinTime;

  double spinTimeOf(Body body) => _sharedSpinTime + (_ownSpinTimes[body] ?? 0);

  double get _sharedSpinTime =>
      _spinPerScrollTime * scrollTime + _extraSpinTime;

  Clocks withScrollTime(double scrollTime) =>
      Clocks._(scrollTime, _extraOrbitTime, _extraSpinTime, _ownSpinTimes);

  Clocks advance({double orbitTime = 0, double spinTime = 0}) => Clocks._(
    scrollTime,
    _extraOrbitTime + orbitTime,
    _extraSpinTime + spinTime,
    _ownSpinTimes,
  );

  /// Adds spin time to one body only.
  Clocks advanceOwnSpinTime(Body body, double spinTime) => Clocks._(
    scrollTime,
    _extraOrbitTime,
    _extraSpinTime,
    {..._ownSpinTimes, body: (_ownSpinTimes[body] ?? 0) + spinTime},
  );
}

/// Time added to the spin, but not to the orbit.
/// Spins the body while keeping it in the same place.
class SpinDrift {
  double get value => _value;
  var _value = 0.0;

  void advance(double seconds) => _value += _spinDriftPerSecond * seconds;
}

const _spinDriftPerSecond = 0.1;

/// Bodies turn faster than they orbit, so a short scroll shows them turn.
const _spinPerScrollTime = 2.0;
