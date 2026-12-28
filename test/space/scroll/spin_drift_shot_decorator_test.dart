import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/clocks.dart';
import 'package:spacetime_portfolio/space/scroll/spin_drift_shot_decorator.dart';

import '../../frames.dart';
import 'scripts.dart';

void main() {
  final script = wideWindowScript();
  final still = script.shotAt(0).clocks;
  late ValueNotifier<bool> isHeld;
  late SpinDriftShotDecorator decorator;

  setUp(() {
    isHeld = ValueNotifier(false);
    decorator = SpinDriftShotDecorator(isHeld: isHeld);
  });

  Clocks nextClocks() => decorator
      .decorate(
        script.shotAt(0),
        script: script,
        elapsedSeconds: 0,
        secondsSinceLastFrame: frameSeconds,
      )
      .clocks;

  double nextSpinStep() {
    final spinTimeBefore = nextClocks().holeSpinTime;
    return nextClocks().holeSpinTime - spinTimeBefore;
  }

  test('the spin drifts without the orbits', () {
    final drifted = nextClocks();
    expect(drifted.holeSpinTime, greaterThan(still.holeSpinTime));
    expect(drifted.orbitTime, still.orbitTime);
  });

  test('the spin slows down to a stop, and only then needs no ticks', () {
    final fullStep = nextSpinStep();

    isHeld.value = true;
    final slowerStep = nextSpinStep();
    expect(slowerStep, inExclusiveRange(0, fullStep));
    expect(nextSpinStep(), inExclusiveRange(0, slowerStep));
    expect(decorator.isTickNeeded.value, isTrue);

    for (var seconds = 0.0; seconds < 5; seconds += frameSeconds) {
      nextClocks();
    }
    expect(nextSpinStep(), 0);
    expect(decorator.isTickNeeded.value, isFalse);
  });

  test('a stopped spin goes back to full speed at once', () {
    final fullStep = nextSpinStep();

    isHeld.value = true;
    for (var seconds = 0.0; seconds < 5; seconds += frameSeconds) {
      nextClocks();
    }
    final stopped = nextClocks().holeSpinTime;
    isHeld.value = false;
    expect(nextClocks().holeSpinTime - stopped, moreOrLessEquals(fullStep));
  });
}
