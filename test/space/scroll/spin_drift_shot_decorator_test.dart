import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/clocks.dart';
import 'package:spacetime_portfolio/space/scroll/spin_drift_shot_decorator.dart';

import '../../frames.dart';
import 'scripts.dart';

void main() {
  test('the spin drifts without the orbits, and keeps its angle once it '
      'stops', () {
    final script = wideWindowScript();
    final isDrifting = ValueNotifier(true);
    final decorator = SpinDriftShotDecorator(isDrifting: isDrifting);
    final still = script.shotAt(0).clocks;
    Clocks nextClocks() => decorator
        .decorate(
          script.shotAt(0),
          script: script,
          elapsedSeconds: 0,
          secondsSinceLastFrame: frameSeconds,
        )
        .clocks;

    final drifted = nextClocks();
    expect(drifted.holeSpinTime, greaterThan(still.holeSpinTime));
    expect(drifted.orbitTime, still.orbitTime);

    isDrifting.value = false;
    expect(nextClocks().holeSpinTime, drifted.holeSpinTime);
  });
}
