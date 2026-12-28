import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/content/content.dart';
import 'package:spacetime_portfolio/space/clocks.dart';
import 'package:spacetime_portfolio/space/scroll/spin_drift_shot_decorator.dart';
import 'package:spacetime_portfolio/space/system/system.dart';

import '../../frames.dart';
import 'scripts.dart';

void main() {
  final script = wideWindowScript();
  final still = script.shotAt(0).clocks;
  final work = bodies[SectionId.work]!;
  late ValueNotifier<bool> areBodiesHeld;
  late ValueNotifier<bool> isHoleHeld;
  late SpinDriftShotDecorator decorator;

  setUp(() {
    areBodiesHeld = ValueNotifier(false);
    isHoleHeld = ValueNotifier(false);
    decorator = SpinDriftShotDecorator(
      areBodiesHeld: areBodiesHeld,
      isHoleHeld: isHoleHeld,
    );
  });

  Clocks nextClocks() => decorator
      .decorate(
        script.shotAt(0),
        script: script,
        elapsedSeconds: 0,
        secondsSinceLastFrame: frameSeconds,
      )
      .clocks;

  test('the spin drifts without the orbits', () {
    final drifted = nextClocks();
    expect(drifted.spinTimeOf(work), greaterThan(still.spinTimeOf(work)));
    expect(drifted.holeSpinTime, greaterThan(still.holeSpinTime));
    expect(drifted.orbitTime, still.orbitTime);
  });

  test('the hole spins on while the bodies are held', () {
    areBodiesHeld.value = true;
    final before = nextClocks();
    final after = nextClocks();

    expect(after.spinTimeOf(work), before.spinTimeOf(work));
    expect(after.holeSpinTime, greaterThan(before.holeSpinTime));
    expect(decorator.isTickNeeded.value, isTrue);
  });

  for (final (spinner, spinTimeIn) in [
    ('the bodies', (Clocks clocks) => clocks.spinTimeOf(work)),
    ('the hole', (Clocks clocks) => clocks.holeSpinTime),
  ]) {
    double nextSpinStep() {
      final spinTimeBefore = spinTimeIn(nextClocks());
      return spinTimeIn(nextClocks()) - spinTimeBefore;
    }

    test(
      'the spin of $spinner slows down to a stop, and only then needs no ticks',
      () {
        final fullStep = nextSpinStep();

        areBodiesHeld.value = true;
        isHoleHeld.value = true;
        final slowerStep = nextSpinStep();
        expect(slowerStep, inExclusiveRange(0, fullStep));
        expect(nextSpinStep(), inExclusiveRange(0, slowerStep));
        expect(decorator.isTickNeeded.value, isTrue);

        for (var seconds = 0.0; seconds < 5; seconds += frameSeconds) {
          nextClocks();
        }
        expect(nextSpinStep(), 0);
        expect(decorator.isTickNeeded.value, isFalse);
      },
    );

    test('the stopped spin of $spinner goes back to full speed at once', () {
      final fullStep = nextSpinStep();

      areBodiesHeld.value = true;
      isHoleHeld.value = true;
      for (var seconds = 0.0; seconds < 5; seconds += frameSeconds) {
        nextClocks();
      }
      final stopped = spinTimeIn(nextClocks());
      areBodiesHeld.value = false;
      isHoleHeld.value = false;
      expect(spinTimeIn(nextClocks()) - stopped, moreOrLessEquals(fullStep));
    });
  }
}
