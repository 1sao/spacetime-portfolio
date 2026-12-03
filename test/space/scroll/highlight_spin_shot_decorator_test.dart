import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/content/content.dart';
import 'package:spacetime_portfolio/space/clocks.dart';
import 'package:spacetime_portfolio/space/scroll/highlight_spin_shot_decorator.dart';
import 'package:spacetime_portfolio/space/system/body.dart';
import 'package:spacetime_portfolio/space/system/system.dart';

import '../../frames.dart';
import 'scripts.dart';

void main() {
  final script = wideWindowScript();
  final still = script.shotAt(0, spinDrift: 0).clocks;
  final (work, about) = (bodies[SectionId.work]!, bodies[SectionId.about]!);

  Clocks clocksAfterHighlightOf(Body body, {required bool isMotionReduced}) {
    final decorator = HighlightSpinShotDecorator(
      highlightedBody: ValueNotifier(body),
      isMotionReduced: ValueNotifier(isMotionReduced),
    );
    var clocks = still;
    for (var seconds = 0.0; seconds < 1; seconds += frameSeconds) {
      clocks = decorator
          .decorate(
            script.shotAt(0, spinDrift: 0),
            script: script,
            elapsedSeconds: seconds,
            secondsSinceLastFrame: frameSeconds,
          )
          .clocks;
    }
    return clocks;
  }

  test('only the highlighted body spins', () {
    final clocks = clocksAfterHighlightOf(work, isMotionReduced: false);

    expect(clocks.spinTimeOf(work), greaterThan(still.spinTimeOf(work)));
    expect(clocks.spinTimeOf(about), still.spinTimeOf(about));
    expect(clocks.holeSpinTime, still.holeSpinTime);
  });

  test('with reduced motion, the highlighted body does not spin', () {
    final clocks = clocksAfterHighlightOf(work, isMotionReduced: true);

    expect(clocks.spinTimeOf(work), still.spinTimeOf(work));
  });
}
