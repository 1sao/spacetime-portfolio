import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/scroll/scroll_script.dart';
import 'package:spacetime_portfolio/space/scroll/wobble_shot_decorator.dart';

import 'package:vector_math/vector_math_64.dart';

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
      script.shotAt(firstPage ?? page),
      script: script,
      elapsedSeconds: elapsedSeconds - seconds,
      secondsSinceLastFrame: frameSeconds,
    );

    final shot = script.shotAt(page);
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

  test('once held, the sway slows down to a stop, and then goes on '
      'from there at once', () {
    final isHeld = ValueNotifier(false);
    final wobble = WobbleShotDecorator(
      fractionOf: wobbleFractionOf,
      isMotionReduced: ValueNotifier(false),
      isHeld: isHeld,
    );
    final shot = script.shotAt(page);
    var elapsedSeconds = 0.0;
    Vector3 nextPosition() {
      elapsedSeconds += frameSeconds;
      return wobble
          .decorate(
            shot,
            script: script,
            elapsedSeconds: elapsedSeconds,
            secondsSinceLastFrame: frameSeconds,
          )
          .camera
          .position;
    }

    // Long enough for the sway to ease in.
    while (elapsedSeconds < 20) {
      nextPosition();
    }
    final held = nextPosition();
    final frameMove = nextPosition().distanceTo(held);
    expect(frameMove, greaterThan(0));
    expect(wobble.isTickNeeded.value, isTrue);

    isHeld.value = true;
    final slowing = nextPosition();
    expect(nextPosition().distanceTo(slowing), inExclusiveRange(0, frameMove));
    expect(wobble.isTickNeeded.value, isTrue);
    for (var seconds = 0.0; seconds < 5; seconds += frameSeconds) {
      nextPosition();
    }
    expect(wobble.isTickNeeded.value, isFalse);
    final stopped = nextPosition();
    for (var frame = 0; frame < 60; frame++) {
      expect(nextPosition().distanceTo(stopped), nearlyEquals(0));
    }

    isHeld.value = false;
    final resumed = nextPosition().distanceTo(stopped);
    expect(resumed, greaterThan(0));
    expect(resumed, lessThan(2 * frameMove));
  });
}
