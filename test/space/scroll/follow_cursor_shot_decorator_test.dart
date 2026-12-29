import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/scroll/follow_cursor_shot_decorator.dart';
import 'package:spacetime_portfolio/space/scroll/scroll_script.dart';
import 'package:spacetime_portfolio/space/station/framing.dart';
import 'package:spacetime_portfolio/space/station/screen_point.dart';
import 'package:spacetime_portfolio/space/station/station.dart';
import 'package:vector_math/vector_math_64.dart';

import '../../frames.dart';
import '../../matchers.dart';
import 'scripts.dart';

void main() {
  final script = wideWindowScript();
  final about = script.stations[1];

  test('on the Landing, the camera turns toward the cursor, slowly', () {
    final run = _FollowRun(script, page: 0)..cursor = Vector2(1, 0.5);
    final soon = run.turnAfter(seconds: 0.1);
    final right = run.turnAfter(seconds: 4);

    expect(soon.azimuth.abs(), lessThan(0.5 * right.azimuth.abs()));
    expect(right.azimuth.abs(), greaterThan(0));
    expect(right.elevation.abs(), nearlyZeroAngle);

    run.cursor = Vector2(0, 0.5);
    final left = run.turnAfter(seconds: 8);

    expect(left.azimuth.sign, -right.azimuth.sign);
  });

  test('after the cursor leaves the window, the camera turns back', () {
    final run = _FollowRun(script, page: 0)..cursor = Vector2(1, 1);
    final turned = run.turnAfter(seconds: 4);

    run.cursor = null;
    final back = run.turnAfter(seconds: 8);

    expect(back.azimuth.abs(), lessThan(0.01 * turned.azimuth.abs()));
    expect(back.elevation.abs(), lessThan(0.01 * turned.elevation.abs()));
  });

  test('in a section, the camera does not turn toward the cursor', () {
    final run = _FollowRun(script, page: about.middleOffset)
      ..cursor = Vector2(1, 1);
    final turn = run.turnAfter(seconds: 4);

    expect(turn.azimuth.abs(), nearlyZeroAngle);
    expect(turn.elevation.abs(), nearlyZeroAngle);
  });

  test('on a Landing turned on its side, a cursor to the side tilts the '
      'camera up or down', () {
    final turned = ScrollScript.showing(
      Station.landing(
        Framing(
          screenPoint: ScreenPoint.fixed(Vector2(0.3, 0.36)),
          focalLength: 400,
          roll: math.pi / 2,
        ),
      ),
    );

    final run = _FollowRun(turned, page: 0)..cursor = Vector2(1, 0.5);
    final turn = run.turnAfter(seconds: 4);

    expect(turn.azimuth.abs(), nearlyZeroAngle);
    expect(turn.elevation.abs(), greaterThan(0.01));
  });

  test('it needs ticks from a move of the cursor until the camera has '
      'turned', () {
    final run = _FollowRun(script, page: 0)..turnAfter(seconds: 1);
    expect(run.follow.isTickNeeded.value, isFalse);

    run.cursor = Vector2(1, 0.5);
    expect(run.follow.isTickNeeded.value, isTrue);
    run.turnAfter(seconds: 20);
    expect(run.follow.isTickNeeded.value, isFalse);
  });

  test('while it is held, the camera stays where it is and needs no '
      'ticks', () {
    final run = _FollowRun(script, page: 0)..cursor = Vector2(1, 0.5);
    final turned = run.turnAfter(seconds: 4);

    run
      ..isHeld = true
      ..cursor = Vector2(0, 0.5);
    expect(run.follow.isTickNeeded.value, isFalse);
    expect(run.turnAfter(seconds: 4).azimuth, nearlyEquals(turned.azimuth));
  });

  test('with reduced motion, the camera does not turn', () {
    final run = _FollowRun(script, page: 0, isMotionReduced: true)
      ..cursor = Vector2(1, 1);
    final turn = run.turnAfter(seconds: 4);

    expect(turn.azimuth.abs(), nearlyZeroAngle);
    expect(turn.elevation.abs(), nearlyZeroAngle);
  });
}

/// A [FollowCursorShotDecorator] over the script's shot at [page].
class _FollowRun {
  _FollowRun(this.script, {required this.page, bool isMotionReduced = false}) {
    follow = FollowCursorShotDecorator(
      cursorPosition: _cursor,
      fractionOf: followCursorFractionOf,
      isMotionReduced: ValueNotifier(isMotionReduced),
      isHeld: _isHeld,
    );
  }

  final ScrollScript script;
  final double page;
  final _cursor = ValueNotifier<Vector2?>(null);
  final _isHeld = ValueNotifier(false);

  set cursor(Vector2? position) => _cursor.value = position;
  set isHeld(bool isHeld) => _isHeld.value = isHeld;
  late final FollowCursorShotDecorator follow;
  var _elapsedSeconds = 0.0;

  /// How the camera's direction from its target differs from the shot's,
  /// after [seconds] more of frames.
  ({double azimuth, double elevation}) turnAfter({required double seconds}) {
    final shot = script.shotAt(page);
    var followed = shot;
    for (
      var runSeconds = 0.0;
      runSeconds < seconds;
      runSeconds += frameSeconds
    ) {
      _elapsedSeconds += frameSeconds;
      followed = follow.decorate(
        shot,
        script: script,
        elapsedSeconds: _elapsedSeconds,
        secondsSinceLastFrame: frameSeconds,
      );
    }
    final from = shot.camera.fromTarget;
    final to = followed.camera.fromTarget;
    return (
      azimuth: to.azimuth - from.azimuth,
      elevation: to.elevation - from.elevation,
    );
  }
}
