import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/is_visitor_reading.dart';
import 'package:spacetime_portfolio/scene/twinkle_step.dart';
import 'package:spacetime_portfolio/viewport/lifecycle_resumed.dart';

void main() {
  testWidgets('the stars twinkle more slowly while the visitor reads, and '
      'stand still while the app is not resumed', (tester) async {
    final isVisitorReading = ValueNotifier(false);
    final container = ProviderContainer.test(
      overrides: [
        isVisitorReadingProvider.overrideWithValue(isVisitorReading),
        isLifecycleResumedProvider.overrideWithBuild((_, _) => true),
      ],
    );
    final twinkleStep = container.listen(twinkleStepProvider, (_, _) {}).read();
    Future<int> stepsInTwoSeconds() async {
      final stepBefore = twinkleStep.value;
      await tester.pump(const Duration(seconds: 2));
      return twinkleStep.value - stepBefore;
    }

    final steps = await stepsInTwoSeconds();
    isVisitorReading.value = true;
    expect(await stepsInTwoSeconds(), inExclusiveRange(0, steps));

    container.read(isLifecycleResumedProvider.notifier).state = false;
    expect(await stepsInTwoSeconds(), 0);
  });
}
