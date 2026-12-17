import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/scroll/scroll_script.dart';
import 'package:spacetime_portfolio/space/scroll/wobble_shot_decorator.dart';

import '../../frames.dart';
import '../../matchers.dart';
import 'scripts.dart';

void main() {
  final script = wideWindowScript();
  final about = script.stations[1];

  /// How far the camera is from where it would be with no wobble, at
  /// [elapsedSeconds], after [seconds] at [page]. Before that, the wobble saw
  /// one frame at [firstPage].
  double swayAt(
    double elapsedSeconds, {
    required double seconds,
    required double page,
    double? firstPage,
    bool isReduced = false,
  }) {
    final wobble = WobbleShotDecorator(
      fractionOf: wobbleFractionOf,
      isMotionReduced: ValueNotifier(isReduced),
      isHeld: ValueNotifier(false),
    );
    wobble.decorate(
      script.shotAt(firstPage ?? page, spinDrift: 0),
      script: script,
      elapsedSeconds: elapsedSeconds - seconds,
      secondsSinceLastFrame: frameSeconds,
    );

    final shot = script.shotAt(page, spinDrift: 0);
    late Shot wobbled;
    for (
      var frameElapsedSeconds = elapsedSeconds - seconds;
      frameElapsedSeconds < elapsedSeconds;
      frameElapsedSeconds += frameSeconds
    ) {
      wobbled = wobble.decorate(
        shot,
        script: script,
        elapsedSeconds: frameElapsedSeconds + frameSeconds,
        secondsSinceLastFrame: frameSeconds,
      );
    }

    return wobbled.camera.position.distanceTo(shot.camera.position);
  }

  final page = about.middleOffset;

  test('the camera sways in a section, not on the Landing', () {
    expect(swayAt(10, seconds: 4, page: page), greaterThan(0));
    expect(swayAt(10, seconds: 4, page: 0), nearlyEquals(0));
  });

  test('after the Landing, the sway eases in', () {
    expect(
      swayAt(10, seconds: 4 * frameSeconds, page: page, firstPage: 0),
      lessThan(0.5 * swayAt(10, seconds: 4, page: page)),
    );
  });

  test('with reduced motion, the camera does not sway', () {
    expect(
      swayAt(10, seconds: 4, page: page, isReduced: true),
      nearlyEquals(0),
    );
  });
}
