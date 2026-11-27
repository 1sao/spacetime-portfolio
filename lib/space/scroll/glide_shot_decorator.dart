import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:vector_math/vector_math_64.dart' show mix;

import '../camera/camera.dart';
import '../combined_value.dart';
import '../easing.dart';
import '../range.dart';
import 'camera_route.dart';
import 'scroll_script.dart';
import 'shot_decorator.dart';

/// Slows down camera movements. The camera follows the scroll with a delay,
/// and settles when the scroll is finished.
///
/// It replaces the shot's scroll time,
/// so it may undo what a decorator before it did.
class GlideShotDecorator implements ShotDecorator {
  GlideShotDecorator(this.inputs)
    : _page = _PageMotion(inputs.value.pageOffset),
      _state = ValueNotifier(_Resting(inputs.value.pageOffset));

  final ValueListenable<GlideInputs> inputs;

  _PageMotion _page;
  final ValueNotifier<_GlideState> _state;
  Shot? _lastShot;

  /// In rad per second.
  double _turnSpeed = 0;

  @override
  ValueListenable<bool> get isTickNeeded => _isTickNeeded;
  late final _isTickNeeded = combine2(
    inputs,
    _state,
    (inputs, state) => switch (state) {
      _Resting(:final offset) =>
        (offset - inputs.pageOffset).abs() >= _maxSettledGap,
      _Flying() => true,
    },
  );

  @override
  void dispose() {
    _isTickNeeded.dispose();
    _state.dispose();
  }

  @override
  Shot decorate(
    Shot shot, {
    required ScrollScript script,
    required double elapsedSeconds,
    required double secondsSinceLastFrame,
  }) {
    final (:pageOffset, :pageDestination, :isMotionReduced) = inputs.value;

    if (isMotionReduced) {
      _jumpTo(pageOffset);
      return _lastShot = shot;
    }

    final seconds = secondsSinceLastFrame;
    if (seconds == 0) return _lastShot = _state.value.shot(shot, script);

    _page.update(pageOffset, seconds);
    final state = _state.value;
    final frame = _GlideFrame(
      script: script,
      page: _page,
      pendingDestination: pageDestination,
      seconds: seconds,
      lastShot: _lastShot ?? state.shot(shot, script),
      turnSpeed: _turnSpeed,
    );
    _state.value = switch (frame.pendingDestination) {
      final destination? when !state.isFlyingTo(destination, frame) =>
        _ToDestination(
          frame.startFlight(
            destination,
            durationSeconds: _toDestinationSeconds,
          ),
        ),
      _ => state.next(frame),
    };
    final glided = _state.value.shot(shot, script);
    if (_lastShot case final last?) {
      _turnSpeed = last.camera.forward.angleTo(glided.camera.forward) / seconds;
    }
    return _lastShot = glided;
  }

  void _jumpTo(double pageOffset) {
    _page = _PageMotion(pageOffset);
    _state.value = _Resting(pageOffset);
    _turnSpeed = 0;
  }
}

/// What the glide reads from outside the scene. [pageDestination] is where
/// the site's own scroll animation takes the page, while one runs.
typedef GlideInputs = ({
  double pageOffset,
  double? pageDestination,
  bool isMotionReduced,
});

/// What the glide does. At each frame that adds time, the glide moves to
/// the next state:
///
/// ```text
/// From            When                       To
/// any state       new destination            ToDestination
/// Resting         page moves, not too fast   Drifting or Settling
/// Settling        page scrolls               Drifting
/// Drifting,       too fast                   Holding
///   Settling
/// Holding         not too fast               Drifting or Settling
/// ToDestination   target not current         Holding if too fast,
///                                            else Drifting or Settling
/// Drifting,       done                       Resting
///   Settling,
///   ToDestination
/// ```
///
/// The decorator applies the first rule, and each state's [next] the
/// others.
sealed class _GlideState {
  _GlideState next(_GlideFrame frame);

  /// [pageShot], the script's shot at the page, with the glide's scroll
  /// time, cue and camera.
  Shot shot(Shot pageShot, ScrollScript script);

  /// If the glide flies to the end of the site's scroll animation at
  /// [target].
  bool isFlyingTo(double target, _GlideFrame frame) => false;
}

/// The camera stands still at the script's shot at [offset].
final class _Resting extends _GlideState {
  _Resting(this.offset);

  final double offset;

  @override
  Shot shot(Shot pageShot, ScrollScript script) {
    final own = script.shotAt(offset, spinDrift: 0);
    return pageShot.copyWith(
      clocks: pageShot.clocks.copyWith(scrollTime: own.clocks.scrollTime),
      cue: own.cue,
      cameraAt: own.cameraAt,
    );
  }

  @override
  _GlideState next(_GlideFrame frame) =>
      (offset - frame.page.offset).abs() < _maxSettledGap ||
          frame.isMovingTooFast
      ? this
      : frame.driftOrSettle();
}

/// The camera mixes from where [flight] started to its target.
sealed class _Flying extends _GlideState {
  _Flying(this.flight);

  final _Flight flight;

  @override
  Shot shot(Shot pageShot, ScrollScript script) =>
      flight.shot(pageShot, script);

  /// Moves [flight] on. When it is done, the glide rests at its target.
  _GlideState continueOrRest(_GlideFrame frame) =>
      flight.advance(frame.seconds).isDone
      ? _Resting(flight.targetOffset)
      : this;
}

/// Flies after a page that scrolls, and on to where it stops. When the page
/// stops, it keeps its flight: a new flight would start slower, and the
/// camera would slow down.
final class _Drifting extends _Flying {
  _Drifting(super.flight);

  @override
  _GlideState next(_GlideFrame frame) {
    if (frame.isMovingTooFast) return _Holding(flight.advance(frame.seconds));
    flight.targetOffset = frame.page.offset;
    return continueOrRest(frame);
  }
}

/// Flies to a page that stands still.
final class _Settling extends _Flying {
  _Settling(super.flight);

  @override
  _GlideState next(_GlideFrame frame) {
    if (frame.isMovingTooFast) return _Holding(flight.advance(frame.seconds));
    if (frame.page.isScrolling) return frame.driftOrSettle();
    flight.targetOffset = frame.page.offset;
    return continueOrRest(frame);
  }
}

/// Flies to its old target while the page moves too fast.
/// Once it's no longer too fast, starts a flight.
final class _Holding extends _Flying {
  _Holding(super.flight);

  @override
  _GlideState next(_GlideFrame frame) => frame.isMovingTooFast
      ? _Holding(flight.advance(frame.seconds))
      : frame.driftOrSettle();
}

/// Flies to the end of the site's scroll animation.
/// More smooth compared to others, as we don't need to guess the destination.
final class _ToDestination extends _Flying {
  _ToDestination(super.flight);

  @override
  bool isFlyingTo(double target, _GlideFrame frame) =>
      flight.targetOffset == target && _isHeadingToOrAtTarget(frame);

  bool _isHeadingToOrAtTarget(_GlideFrame frame) =>
      frame.pendingDestination == flight.targetOffset ||
      frame.page.offset == flight.targetOffset;

  @override
  _GlideState next(_GlideFrame frame) {
    if (_isHeadingToOrAtTarget(frame)) return continueOrRest(frame);
    if (frame.isMovingTooFast) return _Holding(flight.advance(frame.seconds));
    return frame.driftOrSettle();
  }
}

/// What a glide state needs to pick the next one.
class _GlideFrame {
  _GlideFrame({
    required this.script,
    required this.page,
    required this.pendingDestination,
    required this.seconds,
    required this.lastShot,
    required this.turnSpeed,
  });

  final ScrollScript script;
  final _PageMotion page;

  /// Where a manual scroll animation is taking the page, if any.
  final double? pendingDestination;

  final double seconds;
  final Shot lastShot;

  /// In rad per second.
  final double turnSpeed;

  /// If the page moves so fast that it will get past the station ahead
  /// before a flight could aim at it. A camera that turned to each station
  /// that a fling passes would twitch.
  bool get isMovingTooFast =>
      page.isScrolling &&
      page.secondsToPassStation(script) < _minSecondsToPassStation;

  _GlideState driftOrSettle() => page.isScrolling
      ? _Drifting(startFlight(page.offset, durationSeconds: _driftSeconds))
      : _Settling(startFlight(page.offset, durationSeconds: _settleSeconds));

  /// From the shot of the last frame, moved on by this frame's [seconds].
  _Flight startFlight(double targetOffset, {required double durationSeconds}) {
    final to = script.shotAt(targetOffset, spinDrift: 0);
    return _Flight(
      durationSeconds: durationSeconds,
      fromScrollTime: lastShot.clocks.scrollTime,
      fromCamera: lastShot.camera,
      toAtDeparture: to.camera,
      initialTurnSpeed: turnSpeed,
      targetOffset: targetOffset,
    ).advance(seconds);
  }
}

/// The page's offset and how it moves.
class _PageMotion {
  _PageMotion(this._offset);

  double get offset => _offset;
  double _offset;

  /// In logical pixels per second.
  double _velocity = 0;

  double _stillSeconds = 0;

  void update(double offset, double seconds) {
    // A browser sends scroll events at uneven times, so some frames see no
    // change.
    _velocity = _velocity.approached(
      (offset - _offset) / seconds,
      seconds: seconds,
      halfLifeSeconds: _pageVelocityHalfLifeSeconds,
    );
    _stillSeconds = offset == _offset ? _stillSeconds + seconds : 0;
    _offset = offset;
  }

  /// A browser sends scroll events at uneven times, so the page counts as
  /// scrolling until it stays still for a moment.
  bool get isScrolling => _stillSeconds < _scrollEndSeconds;

  /// The seconds until the page gets past the station that it is at or
  /// heading for, at its speed now. Infinite for a page that stands still.
  double secondsToPassStation(ScrollScript script) {
    if (_velocity == 0) return double.infinity;
    final isScrollingDown = _velocity > 0;
    final Range(:start, :end) = script
        .holdAhead(_offset, isScrollingDown: isScrollingDown)
        .scrollOffsets;
    return ((isScrollingDown ? end : start) - _offset) / _velocity;
  }
}

/// A flight from the shot where it starts to the shot at [targetOffset]. It
/// mixes the two, with more of the target as it goes on.
class _Flight {
  _Flight({
    required this.durationSeconds,
    required this.fromScrollTime,
    required this.fromCamera,
    required this.toAtDeparture,
    required double initialTurnSpeed,
    required this.targetOffset,
  }) : _initialSpeedRatio = _initialSpeedRatioOf(
         initialTurnSpeed,
         turn: fromCamera.forward.angleTo(toAtDeparture.forward),
         durationSeconds: durationSeconds,
       );

  final double durationSeconds;
  final double fromScrollTime;
  final Camera fromCamera;

  /// The camera at [targetOffset] when the flight starts. With [fromCamera],
  /// it fixes the side that the camera turns around the hole.
  final Camera toAtDeparture;

  /// How fast the flight starts, compared to its average speed. At 1, it
  /// starts at its average speed.
  final double _initialSpeedRatio;

  double targetOffset;
  double _elapsedSeconds = 0;

  bool get isDone => _elapsedSeconds >= durationSeconds;

  _Flight advance(double seconds) {
    _elapsedSeconds += seconds;
    return this;
  }

  /// A cubic from 0, at [_initialSpeedRatio], to 1, with no slope at the end.
  double get fraction {
    final u = (_elapsedSeconds / durationSeconds).clamp(0.0, 1.0);
    return (u * u * u - 2 * u * u + u) * _initialSpeedRatio +
        u * u * (3 - 2 * u);
  }

  /// [pageShot] with the flight's scroll time, cue and camera.
  Shot shot(Shot pageShot, ScrollScript script) {
    final to = script.shotAt(targetOffset, spinDrift: 0);
    final route = script.routeInto(to.cue);
    return pageShot.copyWith(
      clocks: pageShot.clocks.copyWith(
        scrollTime: mix(fromScrollTime, to.clocks.scrollTime, fraction),
      ),
      cue: to.cue,
      cameraAt: (orbitTime) => route == null
          ? to.cameraAt(orbitTime)
          : mixCameras(
              fromCamera,
              to.cameraAt(orbitTime),
              fraction,
              route,
              fromAtDeparture: fromCamera,
              toAtDeparture: toAtDeparture,
            ),
    );
  }
}

double _initialSpeedRatioOf(
  double turnSpeed, {
  required double turn,
  required double durationSeconds,
}) => turn == 0
    ? 0
    : math.min(_maxInitialSpeedRatio, turnSpeed * durationSeconds / turn);

extension on ScrollScript {
  /// The route of the move into [cue], or out of the first hold. Null for a
  /// script with no moves.
  CameraRoute? routeInto(Cue cue) {
    if (cue is Move) return cue.route;
    final index = cues.indexOf(cue);
    final move = index > 0 ? cues[index - 1] : cues.elementAtOrNull(1);
    return (move as Move?)?.route;
  }

  /// The hold at [scrollOffset], or in a move, the hold that the move leads
  /// to in the direction of travel.
  Hold holdAhead(double scrollOffset, {required bool isScrollingDown}) {
    final cue = cueAt(scrollOffset);
    if (cue is Hold) return cue;
    return cues[cues.indexOf(cue) + (isScrollingDown ? 1 : -1)] as Hold;
  }
}

/// After a page that scrolls.
const _driftSeconds = 2.0;

/// To a page that stands still.
const _settleSeconds = 1.2;

/// A scroll animation to a destination takes this long.
const _toDestinationSeconds = 1.2;

/// A page that stays still this long has stopped.
const _scrollEndSeconds = 0.15;

/// While the page scrolls, a flight heads only for a station that the page
/// takes at least this long to get past, at its speed.
const _minSecondsToPassStation = 0.3;

const _maxInitialSpeedRatio = 1.0;

/// How quickly the measured page velocity follows the page.
const _pageVelocityHalfLifeSeconds = 0.035;

/// In logical pixels: a glide this near the page is at it.
const _maxSettledGap = 0.5;
