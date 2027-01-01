import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/ui/reading/laser_eyes.dart';

void main() {
  Future<void> pumpEyes(
    WidgetTester tester, {
    required bool areLit,
    bool isMotionReduced = false,
    VoidCallback? onTapBehind,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: isMotionReduced),
      child: Stack(
        textDirection: .ltr,
        fit: .expand,
        children: [
          GestureDetector(behavior: .opaque, onTap: onTapBehind),
          LaserEyes(areLit: areLit, pupils: const [FractionalOffset.center]),
        ],
      ),
    ),
  );

  testWidgets('laser eyes need no frames after they go out', (tester) async {
    await pumpEyes(tester, areLit: true);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isTrue);

    await pumpEyes(tester, areLit: false);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets(
    'laser eyes keep flickering when they light up again while they fade',
    (tester) async {
      await pumpEyes(tester, areLit: true);
      await tester.pump(const Duration(seconds: 1));
      await pumpEyes(tester, areLit: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await pumpEyes(tester, areLit: true);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isTrue);
    },
  );

  testWidgets('with reduced motion, laser eyes do not flicker', (tester) async {
    await pumpEyes(tester, areLit: true, isMotionReduced: true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('laser eyes let a tap through to the widget behind them', (
    tester,
  ) async {
    var tapCount = 0;
    await pumpEyes(tester, areLit: true, onTapBehind: () => tapCount++);
    await tester.tapAt(tester.getCenter(find.byType(LaserEyes)));
    expect(tapCount, 1);
  });
}
