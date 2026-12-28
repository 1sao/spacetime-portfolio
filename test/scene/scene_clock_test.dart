import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/scene_clock.dart';

import '../matchers.dart';

void main() {
  testWidgets('the clock ticks only while something needs it, and goes on '
      'from where it stopped', (tester) async {
    final isTickNeeded = ValueNotifier(true);
    final clock = SceneClock()
      ..addTickReason(ValueNotifier(false))
      ..addTickReason(isTickNeeded);
    addTearDown(clock.dispose);
    // The ticker's first frame starts its time.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(clock.value, nearlyEquals(1));

    isTickNeeded.value = false;
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pump(const Duration(seconds: 5));
    expect(clock.value, nearlyEquals(1));

    isTickNeeded.value = true;
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(clock.value, nearlyEquals(2));
  });
}
