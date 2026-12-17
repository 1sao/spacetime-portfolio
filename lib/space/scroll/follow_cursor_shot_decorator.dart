import 'package:flutter/foundation.dart';
import 'package:vector_math/vector_math_64.dart';

import '../camera/camera.dart';
import '../camera/camera_turn.dart';
import '../easing.dart';
import 'eased_station_fraction.dart';
import 'scroll_script.dart';
import 'shot_decorator.dart';

/// Turns the camera a little toward the cursor. The turn eases in and out
/// as the station changes, by the fraction that `fractionOf` gives it.
class FollowCursorShotDecorator implements ShotDecorator {
  FollowCursorShotDecorator({
    required this.cursorPosition,
    required double Function(PositionedStation station) fractionOf,
    required this.isMotionReduced,
  }) : _fraction = EasedStationFraction(
         fractionOf,
         halfLifeSeconds: _fractionHalfLifeSeconds,
       );

  /// Where the cursor is on the screen, as a fraction of the screen's size:
  /// (0, 0) at the top left, (1, 1) at the bottom right. Null while no
  /// cursor is on the screen.
  final ValueListenable<Vector2?> cursorPosition;

  final ValueListenable<bool> isMotionReduced;
  final EasedStationFraction _fraction;

  /// The position that the camera turns toward. It follows the cursor
  /// slowly, and goes back to the middle when the cursor leaves.
  var _followedPosition = _middle;

  @override
  ValueListenable<bool> get isTickNeeded => _fraction.isChanging;

  @override
  void dispose() => _fraction.dispose();

  @override
  Shot decorate(
    Shot shot, {
    required ScrollScript script,
    required double elapsedSeconds,
    required double secondsSinceLastFrame,
  }) {
    if (isMotionReduced.value) {
      _fraction.clear();
      _followedPosition = _middle;
      return shot;
    }
    _fraction.follow(shot.station, seconds: secondsSinceLastFrame);
    final target = cursorPosition.value ?? _middle;
    _followedPosition = _followedPosition.approached(
      target,
      seconds: secondsSinceLastFrame,
      halfLifeSeconds: _followHalfLifeSeconds,
    );
    // Stop at the target when the rest of the turn cannot be seen. Without
    // this, the camera moves by ever smaller steps for half a minute.
    if (_followedPosition.distanceTo(target) < _maxUnseenDistance) {
      _followedPosition = target.clone();
    }
    return shot.turnedBy(
      shot.camera.turnToward(_followedPosition) * _fraction.value,
    );
  }
}

/// The intensity of the cursor follow, depending on where the page is.
double followCursorFractionOf(PositionedStation station) =>
    station.isLanding ? 1 : 0;

extension on Camera {
  /// On a camera turned on its side, the cursor's x tilts it up or down.
  CameraTurn turnToward(Vector2 position) {
    final fromMiddle = (position - _middle) * 2;
    final (:dx, :dy) = unrolled(fromMiddle.x, fromMiddle.y);
    return CameraTurn(
      azimuth: -_azimuthAtScreenEdge * dx,
      elevation: _elevationAtScreenEdge * dy,
    );
  }
}

final _middle = Vector2.all(0.5);

/// In rad, for a cursor at the screen's edge.
const _azimuthAtScreenEdge = 0.05;
const _elevationAtScreenEdge = 0.03;

/// How quickly the camera follows the cursor.
const _followHalfLifeSeconds = 0.62;

/// As a fraction of the screen's size. It turns the camera by less than
/// 1e-5 rad, far less than a pixel.
const _maxUnseenDistance = 1e-4;

/// How quickly the turn changes to the fraction of a new station.
const _fractionHalfLifeSeconds = 0.55;
