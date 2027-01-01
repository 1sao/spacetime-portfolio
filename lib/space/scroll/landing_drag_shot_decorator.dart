import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../utils/combined_value.dart';
import '../camera/camera_turn.dart';
import '../easing.dart';
import '../system/system.dart';
import 'scroll_script.dart';
import 'shot_decorator.dart';

/// A drag on the Landing: while the pointer is down, it runs the clocks on
/// and turns the camera about its target. When the drag ends, both run back.
///
/// The page reports the pointer with [startDrag], [dragBy] and [endDrag],
/// only while the Landing shows. The decorator applies what they report at
/// the next frame.
class LandingDragShotDecorator implements ShotDecorator {
  LandingDragShotDecorator({required this.isMotionReduced});

  final ValueListenable<bool> isMotionReduced;

  /// The events that the next frame applies.
  final _pendingEvents = ValueNotifier<List<_DragEvent>>(const []);
  final _state = ValueNotifier<_DragState>(const _Still());

  /// Whether the pointer is down, as of the last frame.
  late final CombinedValue<bool> isDragging = _state.map(
    (state) => state is _Dragging,
  );

  void startDrag() => _add(const _DragStart());

  /// [dx] and [dy] are in logical pixels on the screen.
  void dragBy(double dx, double dy) => _add(_DragMove(dx, dy));

  void endDrag() => _add(const _DragEnd());

  void _add(_DragEvent event) =>
      _pendingEvents.value = [..._pendingEvents.value, event];

  @override
  late final CombinedValue<bool> isTickNeeded = combine2(
    _pendingEvents,
    _state,
    (events, state) => events.isNotEmpty || state is! _Still,
  );

  @override
  void dispose() {
    isTickNeeded.dispose();
    isDragging.dispose();
    _pendingEvents.dispose();
    _state.dispose();
  }

  @override
  Shot decorate(
    Shot shot, {
    required ScrollScript script,
    required double elapsedSeconds,
    required double secondsSinceLastFrame,
  }) {
    var state = _state.value;
    for (final event in _pendingEvents.value) {
      state = _next(state, event, shot);
    }

    _state.value = state.advance(
      secondsSinceLastFrame,
      isMotionReduced: isMotionReduced.value,
    );
    _pendingEvents.value = const [];

    final offsets = _state.value.offsets;
    if (offsets.isNone) return shot;

    return shot
        .copyWith(
          clocks: shot.clocks.advance(
            orbitTime: offsets.orbitTime,
            bodySpinTime: offsets.bodySpinTime,
            holeSpinTime: offsets.holeSpinTime,
          ),
        )
        .turnedBy(offsets.turn);
  }

  /// What the drag does. At each frame and event,
  /// the drag moves to the next state:
  /// ```text
  /// any state   press     Dragging, from the offsets now
  /// Dragging    move      Dragging, moved
  /// Dragging    release   Rewinding, or Still with no offsets
  /// Rewinding   done      Still
  /// ```
  ///
  /// [_DragState.advance] applies the last rule.
  _DragState _next(_DragState state, _DragEvent event, Shot shot) =>
      switch ((state, event)) {
        (_, _DragStart()) => _Dragging(state.offsets),
        (_Dragging(:final offsets), _DragMove(:final dx, :final dy)) =>
          _Dragging(offsets.movedBy(shot.camera.unrolled(dx, dy))),
        (_Dragging(:final offsets), _DragEnd()) =>
          offsets.isNone
              ? const _Still()
              : _Rewinding(
                  offsets.withFewDiskTurns,
                  isMotionReduced: isMotionReduced.value,
                ),
        _ => state,
      };
}

/// What the drag does to the shot, from one frame to the next.
sealed class _DragState {
  const _DragState();

  _DragOffsets get offsets;

  /// The state after [seconds] more.
  _DragState advance(double seconds, {required bool isMotionReduced});
}

final class _Still extends _DragState {
  const _Still();

  @override
  _DragOffsets get offsets => _DragOffsets.none;

  @override
  _DragState advance(double seconds, {required bool isMotionReduced}) => this;
}

/// The pointer is down. While it stays down, the clocks also run on.
final class _Dragging extends _DragState {
  const _Dragging(this.offsets);

  @override
  final _DragOffsets offsets;

  @override
  _DragState advance(double seconds, {required bool isMotionReduced}) =>
      isMotionReduced ? this : _Dragging(offsets.ranOn(seconds));
}

/// The offsets run back to none.
final class _Rewinding extends _DragState {
  _Rewinding(this._from, {required bool isMotionReduced})
    : _durationSeconds = isMotionReduced
          ? _reducedMotionRewindSeconds
          : math.min(
              _minRewindSeconds +
                  _rewindSecondsPerDoubling *
                      math.log(1 + _from.orbitTime) /
                      math.ln2,
              _maxRewindSeconds,
            ),
      _elapsedSeconds = 0;

  const _Rewinding._elapsed(
    this._from,
    this._durationSeconds,
    this._elapsedSeconds,
  );

  final _DragOffsets _from;
  final double _durationSeconds;
  final double _elapsedSeconds;

  @override
  _DragOffsets get offsets =>
      _from.scaled(1 - easeInOutQuint(_elapsedSeconds / _durationSeconds));

  @override
  _DragState advance(double seconds, {required bool isMotionReduced}) {
    final elapsedSeconds = _elapsedSeconds + seconds;
    return elapsedSeconds >= _durationSeconds
        ? const _Still()
        : _Rewinding._elapsed(_from, _durationSeconds, elapsedSeconds);
  }
}

/// What a drag adds to the clocks, and how it turns the camera.
class _DragOffsets {
  const _DragOffsets({
    required this.orbitTime,
    required this.bodySpinTime,
    required this.holeSpinTime,
    required this.turn,
  });

  static const none = _DragOffsets(
    orbitTime: 0,
    bodySpinTime: 0,
    holeSpinTime: 0,
    turn: CameraTurn.none,
  );

  final double orbitTime;
  final double bodySpinTime;
  final double holeSpinTime;
  final CameraTurn turn;

  bool get isNone =>
      orbitTime == 0 &&
      bodySpinTime == 0 &&
      holeSpinTime == 0 &&
      turn == CameraTurn.none;

  /// [move] is an unrolled move on the screen, in logical pixels.
  _DragOffsets movedBy(({double dx, double dy}) move) {
    final (:dx, :dy) = move;
    final pathLength = math.sqrt(dx * dx + dy * dy);
    return _DragOffsets(
      orbitTime: orbitTime + pathLength * _orbitTimePerPixel,
      bodySpinTime: bodySpinTime + pathLength * _bodySpinTimePerPixel,
      holeSpinTime: holeSpinTime,
      turn: CameraTurn(
        azimuth: turn.azimuth - dx * _azimuthPerPixel,
        elevation: (turn.elevation + dy * _elevationPerPixel).clamp(
          _minElevation,
          _maxElevation,
        ),
      ),
    );
  }

  _DragOffsets ranOn(double seconds) => _DragOffsets(
    orbitTime: orbitTime + seconds * _heldOrbitTimePerSecond,
    bodySpinTime: bodySpinTime + seconds * _heldBodySpinTimePerSecond,
    holeSpinTime: holeSpinTime + seconds * _heldHoleSpinTimePerSecond,
    turn: turn,
  );

  /// Drops whole turns of the disk, which does not show. Without this, the disk
  /// would flicker in the rewind after a long hold, because it turns too far
  /// in each frame.
  _DragOffsets get withFewDiskTurns => holeSpinTime < 2 * _diskTurnSpinTime
      ? this
      : _DragOffsets(
          orbitTime: orbitTime,
          bodySpinTime: bodySpinTime,
          holeSpinTime: _diskTurnSpinTime + holeSpinTime % _diskTurnSpinTime,
          turn: turn,
        );

  _DragOffsets scaled(double factor) => _DragOffsets(
    orbitTime: orbitTime * factor,
    bodySpinTime: bodySpinTime * factor,
    holeSpinTime: holeSpinTime * factor,
    turn: turn * factor,
  );
}

sealed class _DragEvent {
  const _DragEvent();
}

class _DragStart extends _DragEvent {
  const _DragStart();
}

class _DragMove extends _DragEvent {
  const _DragMove(this.dx, this.dy);

  final double dx;
  final double dy;
}

class _DragEnd extends _DragEvent {
  const _DragEnd();
}

const _orbitTimePerPixel = 0.006;
const _bodySpinTimePerPixel = 0.02;

/// While the pointer is down, orbit time and the bodies' spin time also grow at
/// these rates, with or without a move.
const _heldOrbitTimePerSecond = 0.35;
const _heldBodySpinTimePerSecond = 0.8;

/// Turns the disk at 2.8 rad/s while the pointer is down, on top of its slow
/// spin at rest.
const _heldHoleSpinTimePerSecond = 2.8 / holeDiskSpinRate;

/// In rad per logical pixel.
const _azimuthPerPixel = 0.0045;
const _elevationPerPixel = 0.0035;

/// In rad.
const _minElevation = -0.45;
const _maxElevation = 0.85;

/// The spin time in which the disk makes one turn.
const _diskTurnSpinTime = 2 * math.pi / holeDiskSpinRate;

const _minRewindSeconds = 1.35;

/// A rewind takes this much longer each time 1 + the orbit time that the
/// drag added doubles.
const _rewindSecondsPerDoubling = 0.4;

const _maxRewindSeconds = 2.4;
const _reducedMotionRewindSeconds = 0.3;
