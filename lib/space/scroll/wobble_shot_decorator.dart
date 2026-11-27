import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../camera/camera_turn.dart';
import '../station/station.dart';
import 'eased_cue_fraction.dart';
import 'scroll_script.dart';
import 'shot_decorator.dart';

/// Sways the camera slowly about its target, so a still view looks alive.
/// The sway eases in and out as the cue changes, by the fraction that
/// `fractionOf` gives it.
class WobbleShotDecorator implements ShotDecorator {
  WobbleShotDecorator({
    required double Function(Cue cue) fractionOf,
    required this.isMotionReduced,
  }) : _fraction = EasedCueFraction(
         fractionOf,
         halfLifeSeconds: _fractionHalfLifeSeconds,
       );

  final ValueListenable<bool> isMotionReduced;
  final EasedCueFraction _fraction;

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
      return shot;
    }
    _fraction.follow(shot.cue, seconds: secondsSinceLastFrame);
    return shot.turnedBy(_swayAt(elapsedSeconds) * _fraction.value);
  }
}

/// The intensity of the sway, depending on where the page is.
double wobbleFractionOf(Cue cue) => switch (cue) {
  Hold(station: LandingStation()) => 0,
  Hold() || Move() => 1,
};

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

/// How quickly the sway changes to the fraction of a new cue.
const _fractionHalfLifeSeconds = 0.55;
