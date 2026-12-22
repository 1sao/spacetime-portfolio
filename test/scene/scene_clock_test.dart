import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/scene_clock.dart';

void main() {
  const second = Duration(seconds: 1);

  testWidgets('while the spin is held, the time runs on and the spin does '
      'not drift', (tester) async {
    var isSpinHeld = false;
    final clock = SceneClock(
      isMotionReduced: () => false,
      isSpinHeld: () => isSpinHeld,
      twinklesPerSecond: () => 0,
    )..addTickReason(ValueNotifier(true));
    addTearDown(clock.dispose);
    await tester.pump();
    await tester.pump(second);
    final drift = clock.value.spinDrift;
    expect(drift, greaterThan(0));

    isSpinHeld = true;
    final seconds = clock.value.elapsedSeconds;
    await tester.pump(second);
    expect(clock.value.elapsedSeconds, greaterThan(seconds));
    expect(clock.value.spinDrift, drift);

    isSpinHeld = false;
    await tester.pump(second);
    expect(clock.value.spinDrift, greaterThan(drift));
  });

  testWidgets('when the twinkles slow down, they go on from their count '
      'rather than jump back', (tester) async {
    var twinklesPerSecond = 2.0;
    final clock = SceneClock(
      isMotionReduced: () => false,
      isSpinHeld: () => false,
      twinklesPerSecond: () => twinklesPerSecond,
    )..addTickReason(ValueNotifier(true));
    addTearDown(clock.dispose);
    await tester.pump();
    await tester.pump(second);
    expect(clock.value.twinkleStep, 2);

    twinklesPerSecond = 1;
    await tester.pump(second);
    expect(clock.value.twinkleStep, 3);
  });
}
