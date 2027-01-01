import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:forge2d/forge2d.dart';

import '../../../utils/coerce.dart';
import 'drop_schedule.dart';
import 'hole_pull.dart';
import 'logo_body.dart';
import 'play_area.dart';
import 'surroundings.dart';
import 'tech_logos.dart';

typedef LogoPose = ({Offset center, double angle});

/// Logos that fall into a [PlayArea], collide, and can be thrown. Lengths are
/// in logical pixels.
///
/// It ticks only while something moves.
class LogoPile extends ChangeNotifier {
  LogoPile({required this.logoHeight}) {
    velocityThreshold = _gravity / 10;
  }

  /// Also the physics engine's unit of length: it works best with bodies about
  /// one unit in size.
  final double logoHeight;

  static const _gravity = 30.0;

  /// In logical pixels. A shorter move of the hole hardly changes the pull, so
  /// it does not wake the logos.
  static const _minHoleMove = 8.0;

  // Split a slow frame into short steps. With long ones, logos sink into each
  // other and the pile shakes.
  static const _maxStepSeconds = 1 / 60;

  // Shorten a longer frame, such as the first one after the tab was hidden, to
  // this. Without this, the logos can stop in mid-air.
  static const _maxFrameSeconds = 4 * _maxStepSeconds;

  // Nearly always, the logos come to rest sooner than this, even after a hard
  // throw.
  static const _maxSecondsToRest = 8.0;

  final _world = World(Vector2(0, _gravity));
  Surroundings? _surroundings;
  final _bodies = <TechLogo, LogoBody>{};
  Offset? _holePosition;

  final _dropSchedule = DropSchedule();

  var _secondsUndisturbed = 0.0;

  late final _ticker = Ticker(_tick);
  var _lastTick = Duration.zero;

  bool get isStill =>
      _bodies.length == TechLogo.values.length &&
      _bodies.values.every((body) => !body.isGrabbed && !body.isAwake);

  /// Null until the logo drops.
  LogoPose? poseOf(TechLogo logo) => switch (_bodies[logo]) {
    null => null,
    LogoBody(:final position, :final angle) => (
      center: Offset(position.x, position.y) * logoHeight,
      angle: angle,
    ),
  };

  /// Replaces the walls, the floor, the text and the obstacle with those of the
  /// [area]. Lets go of a held logo, and moves all logos with the floor.
  void fit(PlayArea area) {
    TechLogo.values.forEach(release);
    final oldSurroundings = _surroundings;
    oldSurroundings?.remove();
    final surroundings = Surroundings(_world, area / logoHeight);
    _surroundings = surroundings;
    if (oldSurroundings == null) return;
    for (final body in _bodies.values) {
      body.moveDown(surroundings.floor - oldSurroundings.floor);
    }
    _secondsUndisturbed = 0;
  }

  /// Drops the logos that have not dropped yet, and runs until all lie still.
  void start() {
    if (_ticker.isActive || isStill) return;
    _lastTick = Duration.zero;
    _ticker.start();
  }

  /// As [start], but instant.
  void skipToRest() {
    for (var step = 0; step < _maxSkippedSteps && !isStill; step++) {
      advance(_maxStepSeconds);
    }
  }

  static const _maxSkippedSteps = 30 * 60;

  /// Pushes every logo that has dropped and is not in the hand. The [speed] is
  /// in logical pixels per second. Positive is down.
  void push(double speed) {
    if (speed == 0) return;
    for (final body in _bodies.values) {
      if (!body.isGrabbed) body.push(speed / logoHeight);
    }
    _secondsUndisturbed = 0;
    start();
  }

  /// The black hole pulls the logos toward its [position].
  void updateHolePosition(Offset position) {
    final oldPosition = _holePosition;
    if (oldPosition != null &&
        (position - oldPosition).distance < _minHoleMove) {
      return;
    }
    _holePosition = position;
    if (_bodies.isEmpty) return;
    for (final body in _bodies.values) {
      body.isAwake = true;
    }
    _secondsUndisturbed = 0;
    start();
  }

  void grab(TechLogo logo, Offset point) {
    final surroundings = _surroundings;
    final body = _bodies[logo];
    if (surroundings == null || body == null) return;
    body.grab(_toWorld(point), surroundings: surroundings);
    start();
  }

  void moveGrab(TechLogo logo, Offset point) =>
      _bodies[logo]?.moveGrab(_toWorld(point));

  void release(TechLogo logo) => _bodies[logo]?.release();

  @visibleForTesting
  void advance(double secondsSinceLastFrame) {
    final surroundings = _surroundings;
    if (surroundings == null) return;
    final seconds = secondsSinceLastFrame.coerceAtMost(_maxFrameSeconds);
    _dropNextLogoIfDue(seconds, surroundings);
    _stepWorld(seconds, surroundings);
    for (final body in _bodies.values) {
      body.collideWithObstacleWhenClear(surroundings);
    }
    _takeBackLostLogos(surroundings);
    _stopTrembling(seconds);
    notifyListeners();
  }

  void _dropNextLogoIfDue(double seconds, Surroundings surroundings) {
    final logo = _dropSchedule.next(
      seconds,
      waiting: [...TechLogo.values.where((it) => !_bodies.containsKey(it))],
    );
    if (logo == null) return;
    _secondsUndisturbed = 0;
    _bodies[logo] = LogoBody.drop(
      _world,
      logo,
      from: surroundings.dropPoint,
      isToRight: _bodies.length.isEven,
    );
  }

  void _stepWorld(double seconds, Surroundings surroundings) {
    final stepCount = (seconds / _maxStepSeconds).ceil();
    for (var step = 0; step < stepCount; step++) {
      if (_holePosition case final hole?) {
        for (final body in _bodies.values) {
          body.gravity =
              _world.gravity +
              holePull(
                _toWorld(hole) - body.massCenter,
                edgeToHole: _toWorld(hole).x - surroundings.right,
              );
        }
      }
      _world.stepDt(seconds / stepCount);
    }
  }

  /// A new size of the area can put a logo inside the text or a wall. It cannot
  /// come back from there on its own, so it drops again.
  void _takeBackLostLogos(Surroundings surroundings) =>
      _bodies.removeWhere((_, body) {
        final isLost = surroundings.contains(body.massCenter);
        if (isLost) body.remove();
        return isLost;
      });

  /// Stops the logos after [_maxSecondsToRest]. Without this, logos that jam
  /// can tremble forever.
  void _stopTrembling(double seconds) {
    final isAnyGrabbed = _bodies.values.any((body) => body.isGrabbed);
    _secondsUndisturbed = isAnyGrabbed ? 0 : _secondsUndisturbed + seconds;
    if (_secondsUndisturbed < _maxSecondsToRest) return;
    for (final body in _bodies.values) {
      body.isAwake = false;
    }
  }

  Vector2 _toWorld(Offset point) =>
      Vector2(point.dx / logoHeight, point.dy / logoHeight);

  void _tick(Duration sinceStart) {
    final sinceLastTick = sinceStart - _lastTick;
    _lastTick = sinceStart;
    advance(sinceLastTick.inMicroseconds / Duration.microsecondsPerSecond);
    if (isStill) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
