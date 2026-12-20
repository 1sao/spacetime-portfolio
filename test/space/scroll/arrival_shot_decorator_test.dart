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
  final about = wideWindowScript().stations[1];
  final aboutPage = about.middleOffset;

  test('the arrival waits until the scene is shown, and ends on the shot '
      'itself', () {
    final run = _ArrivalRun();
    expect(run.remainingAfter(seconds: 5), 1);
    expect(run.arrival.isTickNeeded.value, isFalse);

    run.isSceneShown.value = true;
    expect(run.arrival.isTickNeeded.value, isTrue);
    expect(run.remainingAfter(seconds: 1), inExclusiveRange(0, 1));

    run.remainingAfter(seconds: 2);
    final shot = run.script.shotAt(0, spinDrift: 0);
    expect(run.decorated(shot, seconds: frameSeconds), same(shot));
    expect(run.arrival.isTickNeeded.value, isFalse);
  });

  test("the arrival's first frame does not advance it, however long it "
      'is', () {
    final run = _ArrivalRun(isSceneShown: true);
    expect(run.remainingAt(0, seconds: 5), 1);
  });

  test('a frame of 0 seconds does not advance the arrival', () {
    final run = _ArrivalRun(isSceneShown: true);
    final before = run.remainingAt(0, seconds: frameSeconds);
    expect(run.remainingAt(0, seconds: 0), before);
  });

  test('with reduced motion, the arrival is skipped', () {
    final run = _ArrivalRun(isSceneShown: true, isMotionReduced: true);
    expect(run.remainingAt(0, seconds: frameSeconds), nearlyEquals(0));
    expect(run.arrival.isTickNeeded.value, isFalse);
    expect(run.arrival.isOver.value, isTrue);
  });

  test('the arrival is over only when it has played to its end', () {
    final run = _ArrivalRun(isSceneShown: true);
    run.remainingAfter(seconds: 1);
    expect(run.arrival.isOver.value, isFalse);
    run.remainingAfter(seconds: 2);
    expect(run.arrival.isOver.value, isTrue);
  });

  test('if the page leaves the Landing before the scene is shown, the '
      'arrival never plays', () {
    final run = _ArrivalRun()..remainingAt(aboutPage, seconds: frameSeconds);
    run.isSceneShown.value = true;
    expect(run.remainingAt(0, seconds: frameSeconds), nearlyEquals(0));
  });

  test('a scroll during the arrival lets it play on', () {
    final run = _ArrivalRun(isSceneShown: true)..remainingAt(0, seconds: 0);
    final before = run.remainingAt(0, seconds: frameSeconds);
    final scrolled = run.remainingAt(aboutPage, seconds: frameSeconds);
    expect(scrolled, inExclusiveRange(0, before));
  });
}

/// An [ArrivalShotDecorator] with a fake arrival. The fake turns the camera
/// by its `remaining`, in rad, so a test can read it from the shot.
class _ArrivalRun {
  _ArrivalRun({bool isSceneShown = false, this.isMotionReduced = false})
    : isSceneShown = ValueNotifier(isSceneShown);

  final script = wideWindowScript();
  final ValueNotifier<bool> isSceneShown;
  final bool isMotionReduced;
  late final arrival = ArrivalShotDecorator(
    const _TurnArrival(),
    isSceneShown: isSceneShown,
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
