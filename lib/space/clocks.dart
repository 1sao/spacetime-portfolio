import 'system/body.dart';

/// The scene's two clocks, orbit time and spin time, from the terms that
/// add up to them. Extra spin time can go to the hole, to all bodies or
/// to one body.
class Clocks {
  const Clocks({required this.scrollTime})
    : _extraOrbitTime = 0,
      _extraBodySpinTime = 0,
      _extraHoleSpinTime = 0,
      _ownSpinTimes = const {};

  const Clocks._(
    this.scrollTime,
    this._extraOrbitTime,
    this._extraBodySpinTime,
    this._extraHoleSpinTime,
    this._ownSpinTimes,
  );

  final double scrollTime;

  /// Orbit time on top of [scrollTime]. It adds no spin.
  final double _extraOrbitTime;

  /// Spin time on top of what [scrollTime] adds.
  /// It spins the bodies, but does not move them.
  final double _extraBodySpinTime;

  final double _extraHoleSpinTime;

  final Map<Body, double> _ownSpinTimes;

  double get orbitTime => scrollTime + _extraOrbitTime;

  double get holeSpinTime => _scrollSpinTime + _extraHoleSpinTime;

  double spinTimeOf(Body body) =>
      _scrollSpinTime + _extraBodySpinTime + (_ownSpinTimes[body] ?? 0);

  double get _scrollSpinTime => _spinPerScrollTime * scrollTime;

  Clocks withScrollTime(double scrollTime) => Clocks._(
    scrollTime,
    _extraOrbitTime,
    _extraBodySpinTime,
    _extraHoleSpinTime,
    _ownSpinTimes,
  );

  Clocks advance({
    double orbitTime = 0,
    double bodySpinTime = 0,
    double holeSpinTime = 0,
  }) => Clocks._(
    scrollTime,
    _extraOrbitTime + orbitTime,
    _extraBodySpinTime + bodySpinTime,
    _extraHoleSpinTime + holeSpinTime,
    _ownSpinTimes,
  );

  /// Adds spin time to one body only.
  Clocks advanceOwnSpinTime(Body body, double spinTime) => Clocks._(
    scrollTime,
    _extraOrbitTime,
    _extraBodySpinTime,
    _extraHoleSpinTime,
    {..._ownSpinTimes, body: (_ownSpinTimes[body] ?? 0) + spinTime},
  );
}

/// Bodies turn faster than they orbit, so a short scroll shows them turn.
const _spinPerScrollTime = 1.0;
