import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../utils/combined_value.dart';
import '../camera/camera_turn.dart';
import 'eased_motion_speed.dart';
import 'eased_station_fraction.dart';
import 'scroll_script.dart';
import 'shot_decorator.dart';

/// Sways the camera slowly about its target, so a still view looks alive.
/// The sway eases in and out as the station changes, by the fraction that
/// `fractionOf` gives it.
class WobbleShotDecorator implements ShotDecorator {
  WobbleShotDecorator({
    required double Function(PositionedStation station) fractionOf,
    required this.isMotionReduced,
    required ValueListenable<bool> isHeld,
  }) : _fraction = EasedStationFraction(
         fractionOf,
         halfLifeSeconds: _fractionHalfLifeSeconds,
       ),
       _speed = EasedMotionSpeed(isHeld: isHeld);

  final ValueListenable<bool> isMotionReduced;

  final EasedStationFraction _fraction;
  final EasedMotionSpeed _speed;

  /// How far the sway is behind `elapsedSeconds`. Without this, the sway would
  /// jump when it goes on after a slowdown or a stop.
  var _secondsBehind = 0.0;

  final _hasSway = ValueNotifier(false);

  @override
  late final CombinedValue<bool> isTickNeeded = combine3(
    _fraction.isChanging,
    _hasSway,
    _speed.isMoving,
    (isFractionChanging, hasSway, isSwayMoving) =>
        isFractionChanging || (hasSway && isSwayMoving),
  );

  @override
  void dispose() {
    isTickNeeded.dispose();
    _hasSway.dispose();
    _speed.dispose();
    _fraction.dispose();
  }

  @override
  Shot decorate(
    Shot shot, {
    required ScrollScript script,
    required double elapsedSeconds,
    required double secondsSinceLastFrame,
  }) {
    if (isMotionReduced.value) {
      _fraction.clear();
      _hasSway.value = false;
      return shot;
    }
    _fraction.follow(shot.station, seconds: secondsSinceLastFrame);
    _hasSway.value = _fraction.value > 0;
    _speed.advance(seconds: secondsSinceLastFrame);
    _secondsBehind += (1 - _speed.value) * secondsSinceLastFrame;
    return shot.turnedBy(
      _swayAt(elapsedSeconds - _secondsBehind) * _fraction.value,
    );
  }
}

/// The intensity of the sway, depending on where the page is.
double wobbleFractionOf(PositionedStation station) => station.isLanding ? 0 : 1;

/// The full sway once the scene has run for [elapsedSeconds].
CameraTurn _swayAt(double elapsedSeconds) => CameraTurn(
  azimuth: _azimuthAmplitude * _wave(elapsedSeconds, _azimuthPeriodSeconds),
  elevation:
      _elevationAmplitude * _wave(elapsedSeconds, _elevationPeriodSeconds),
);

/// A sine wave from −1 to 1 that repeats each [periodSeconds].
double _wave(double seconds, double periodSeconds) =>
    math.sin(2 * math.pi * seconds / periodSeconds);

/// In rad.
const _azimuthAmplitude = 0.022;

/// In rad.
const _elevationAmplitude = 0.014;

// Period with no common factor, so the sway does not repeat soon.
const _azimuthPeriodSeconds = 23.0;
// Period with no common factor, so the sway does not repeat soon.
const _elevationPeriodSeconds = 37.0;

/// How quickly the sway changes to the fraction of a new station.
const _fractionHalfLifeSeconds = 0.55;
