import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:forge2d/forge2d.dart';

import '../../../utils/coerce.dart';
import 'drop_schedule.dart';
import 'hole_pull.dart';
import 'logo_body.dart';
import 'logo_hop.dart';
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

  final _world = World(Vector2(0, _gravity))..setContactListener(LogoHop());
  Surroundings? _surroundings;
  Rect? _speechBox;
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
      center: position.toOffset() * logoHeight,
      angle: angle,
    ),
  };

  /// Replaces the walls, the floor, the text and the portrait with those of the
  /// [area]. Lets go of a held logo, and moves all logos with the floor.
  void fit(PlayArea area) {
    TechLogo.values.forEach(release);
    final oldSurroundings = _surroundings;
    oldSurroundings?.remove();
    final surroundings = Surroundings(_world, area / logoHeight);
    _surroundings = surroundings;
    if (_speechBox case final box?) speechBox = box;
    if (oldSurroundings == null) return;
    for (final body in _bodies.values) {
      body.moveDown(surroundings.floor - oldSurroundings.floor);
    }
    _secondsUndisturbed = 0;
  }

  /// The logos bounce off this box. Those that it covers when it opens stay
  /// there until something moves them out. Null while there is no box.
  set speechBox(Rect? box) {
    final isOpening = _speechBox == null && box != null;
    _speechBox = box;
    final surroundings = _surroundings;
    if (surroundings == null) return;
    surroundings.speechBox = box == null ? null : box / logoHeight;
    if (isOpening) {
      for (final body in _bodies.values) {
        body.passThroughSpeechBoxUntilClear(surroundings);
      }
    }
    // Run the physics again. Without this, logos that lay on the box hang in
    // the air after it closes.
    _secondsUndisturbed = 0;
    if (_bodies.isNotEmpty) start();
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

  TechLogo? get heldLogo => TechLogo.values
      .where((logo) => _bodies[logo]?.isGrabbed ?? false)
      .firstOrNull;

  bool isLogoIn(Rect space, TechLogo logo) =>
      _bodies[logo]?.overlaps((space / logoHeight).toShape()) ?? false;

  void grab(TechLogo logo, Offset point) {
    final surroundings = _surroundings;
    final body = _bodies[logo];
    if (surroundings == null || body == null) return;
    body.grab((point / logoHeight).toVector2(), surroundings: surroundings);
    start();
    notifyListeners();
  }

  void moveGrab(TechLogo logo, Offset point) =>
      _bodies[logo]?.moveGrab((point / logoHeight).toVector2());

  void release(TechLogo logo) => _bodies[logo]?.release();

  @visibleForTesting
  void advance(double secondsSinceLastFrame) {
    final surroundings = _surroundings;
    if (surroundings == null) return;
    final seconds = secondsSinceLastFrame.coerceAtMost(_maxFrameSeconds);
    _dropNextLogoIfDue(seconds, surroundings);
    _stepWorld(seconds, surroundings);
    for (final body in _bodies.values) {
      body.collideWithObstaclesWhenClear(surroundings);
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
    final hole = switch (_holePosition) {
      null => null,
      final position => (position / logoHeight).toVector2(),
    };
    final stepCount = (seconds / _maxStepSeconds).ceil();
    for (var step = 0; step < stepCount; step++) {
      if (hole != null) {
        for (final body in _bodies.values) {
          body.gravity =
              _world.gravity +
              holePull(
                hole - body.massCenter,
                edgeToHole: hole.x - surroundings.right,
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
