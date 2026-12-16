import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/shots/highlighted_body.dart';
import 'package:spacetime_portfolio/space/system/system.dart';
import 'package:spacetime_portfolio/ui/body_titles/body_title.dart';
import 'package:spacetime_portfolio/ui/body_titles/leaders_provider.dart';
import 'package:spacetime_portfolio/viewport/lifecycle_resumed.dart';

import '../matchers.dart';
import '../pump_app.dart';
import '../scene/framing/screens.dart';
import '../site_fonts.dart';

void main() {
  setUpAll(loadSiteFonts);

  testWidgets('the body titles do not overlap', (tester) async {
    final windows = [
      for (final screen in screens)
        // A phone held sideways is too short for the titles, which the
        // design accepts.
        if (screen != sidewaysPhone &&
            // TODO: The pixel titles are too wide for the row at the
            // narrowest window that has one. Fall back to the column there,
            // as the TODO on TitleLayout.of says, and test this window again.
            screen.width != 840)
          Size(screen.width, screen.height),
    ];
    tester.reduceMotion();
    await pumpApp(tester, window: windows.first, fakeBodies: false);

    for (final window in windows) {
      tester.view.physicalSize = window;
      await tester.pumpAndSettle();
      final reason = '${window.width}x${window.height}';
      final titles = [
        for (var index = 0; index < bodies.length; index++)
          tester
              .getRect(find.byType(BodyTitle).at(index))
              .deflate(BodyTitle.hitPadding),
      ];

      for (final (index, title) in titles.indexed) {
        for (final other in titles.skip(index + 1)) {
          expect(title.overlaps(other), isFalse, reason: reason);
        }
      }
    }
  });

  testWidgets("each title meets its leader's end at a fractional device "
      'pixel ratio', (tester) async {
    tester.reduceMotion();
    await pumpApp(tester, fakeBodies: false);
    const devicePixelRatio = 1.25;
    tester.view
      ..devicePixelRatio = devicePixelRatio
      ..physicalSize = wideWindow * devicePixelRatio;
    await tester.pumpAndSettle();
    final leaders = tester.container().read(leadersListenableProvider).value!;
    expect(
      leaders.any((leader) => (leader.corner.dy * devicePixelRatio) % 1 != 0),
      isTrue,
      reason: 'the test needs a leader that ends inside a device pixel',
    );

    for (final (index, leader) in leaders.indexed) {
      final title = find.byType(BodyTitle).at(index);
      final rect = tester.getRect(title);
      final corner =
          rect.topLeft +
          BodyTitle.cornerOffset(
            rect.size,
            leader.lean,
            textHeight: BodyTitle.textHeightOf(tester.element(title)),
          );
      expect(corner.dx, nearlyEquals(leader.corner.dx));
      expect(corner.dy, nearlyEquals(leader.corner.dy));
    }
  });

  testWidgets('a hovered title highlights its body only while the app is '
      'resumed', (tester) async {
    tester.reduceMotion();
    await pumpApp(tester, fakeBodies: false, isLifecycleResumed: true);
    await tester.pump();
    final highlightedBody = tester.container().read(highlightedBodyProvider);
    final isResumed = tester.container().read(
      isLifecycleResumedProvider.notifier,
    );

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(
      location: tester.getCenter(find.byType(BodyTitle).first),
    );
    await tester.pump();
    final hoveredBody = highlightedBody.value;
    expect(hoveredBody, isNotNull);

    isResumed.state = false;
    await tester.pump();
    expect(highlightedBody.value, isNull);

    isResumed.state = true;
    await tester.pump();
    expect(
      highlightedBody.value,
      hoveredBody,
      reason: 'the pointer is still on the title',
    );
  });
}

extension on WidgetTester {
  // With reduced motion, the bodies are lined up from the first frame.
  void reduceMotion() {
    final dispatcher = binding.platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
  }
}
