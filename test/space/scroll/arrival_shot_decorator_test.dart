import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/camera/camera_turn.dart';
import 'package:spacetime_portfolio/space/scroll/arrival.dart';
import 'package:spacetime_portfolio/space/scroll/arrival_shot_decorator.dart';
import 'package:spacetime_portfolio/space/scroll/scroll_script.dart';

import '../../frames.dart';
import '../../matchers.dart';
import 'scripts.dart';

void main() {
  final about = wideWindowScript().cues.whereType<Hold>().elementAt(1);
  final aboutPage = about.scrollOffsets.start;

  test('the arrival waits until the scene is ready, and ends on the shot '
      'itself', () {
    final run = _ArrivalRun();
    expect(run.remainingAfter(seconds: 5), 1);
    expect(run.arrival.isTickNeeded.value, isFalse);

    run.isSceneReady.value = true;
    expect(run.arrival.isTickNeeded.value, isTrue);
    expect(run.remainingAfter(seconds: 1), inExclusiveRange(0, 1));

    run.remainingAfter(seconds: 2);
    final shot = run.script.shotAt(0, spinDrift: 0);
    expect(run.decorated(shot, seconds: frameSeconds), same(shot));
    expect(run.arrival.isTickNeeded.value, isFalse);
  });

  test('a frame of 0 seconds does not advance the arrival', () {
    final run = _ArrivalRun(isSceneReady: true);
    final before = run.remainingAt(0, seconds: frameSeconds);
    expect(run.remainingAt(0, seconds: 0), before);
  });

  test('with reduced motion, the arrival is skipped', () {
    final run = _ArrivalRun(isSceneReady: true, isMotionReduced: true);
    expect(run.remainingAt(0, seconds: frameSeconds), nearlyEquals(0));
    expect(run.arrival.isTickNeeded.value, isFalse);
  });

  test('if the page leaves the Landing before the scene is ready, the '
      'arrival never plays', () {
    final run = _ArrivalRun()..remainingAt(aboutPage, seconds: frameSeconds);
    run.isSceneReady.value = true;
    expect(run.remainingAt(0, seconds: frameSeconds), nearlyEquals(0));
  });

  test('a scroll during the arrival, also after a frame of 0 seconds, lets '
      'it play on', () {
    for (final secondsBefore in [0.0, frameSeconds]) {
      final run = _ArrivalRun(isSceneReady: true);
      final before = run.remainingAt(0, seconds: secondsBefore);
      final scrolled = run.remainingAt(aboutPage, seconds: frameSeconds);
      expect(
        scrolled,
        inExclusiveRange(0, before),
        reason: '$secondsBefore s before the scroll',
      );
    }
  });
}

/// An [ArrivalShotDecorator] with a fake arrival. The fake turns the camera
/// by its `remaining`, in rad, so a test can read it from the shot.
class _ArrivalRun {
  _ArrivalRun({bool isSceneReady = false, this.isMotionReduced = false})
    : isSceneReady = ValueNotifier(isSceneReady);

  final script = wideWindowScript();
  final ValueNotifier<bool> isSceneReady;
  final bool isMotionReduced;
  late final arrival = ArrivalShotDecorator(
    const _TurnArrival(),
    isSceneReady: isSceneReady,
    isMotionReduced: ValueNotifier(isMotionReduced),
  );
  var _elapsedSeconds = 0.0;

  Shot decorated(Shot shot, {required double seconds}) {
    _elapsedSeconds += seconds;
    return arrival.decorate(
      shot,
      script: script,
      elapsedSeconds: _elapsedSeconds,
      secondsSinceLastFrame: seconds,
    );
  }

  double remainingAt(double page, {required double seconds}) {
    final shot = script.shotAt(page, spinDrift: 0);
    return decorated(shot, seconds: seconds).camera.fromTarget.azimuth -
        shot.camera.fromTarget.azimuth;
  }

  /// What remains on the Landing after [seconds] of frames.
  double remainingAfter({required double seconds}) {
    for (var passed = 0.0; passed < seconds; passed += frameSeconds) {
      remainingAt(0, seconds: frameSeconds);
    }
    return remainingAt(0, seconds: 0);
  }
}

class _TurnArrival implements Arrival {
  const _TurnArrival();

  @override
  double get durationSeconds => 2;

  @override
  Shot shotAt(Shot shot, {required double remaining}) => shot.copyWith(
    cameraAt: (orbitTime) => shot
        .cameraAt(orbitTime)
        .turnedAboutTarget(CameraTurn(azimuth: remaining, elevation: 0)),
  );
}
