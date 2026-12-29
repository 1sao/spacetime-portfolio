import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/framing/reading_screen_geometry.dart';
import 'package:spacetime_portfolio/scene/framing/scroll_script_provider.dart';
import 'package:spacetime_portfolio/scene/page_scroll.dart';
import 'package:spacetime_portfolio/scene/render/opaque_surface.dart';
import 'package:spacetime_portfolio/ui/sections/about_section.dart';

import '../matchers.dart';
import '../pump_app.dart';

void main() {
  testWidgets('the reading screen comes into view in the arrival', (
    tester,
  ) async {
    await pumpApp(tester, loadsBlankScene: true);
    await tester.pump();
    expect(tester.panelTop, atLeastNearly(wideWindow.height));

    await tester.loadScene();
    await tester.pumpAndSettle();
    expect(tester.panelTop, lessThan(wideWindow.height));
  });

  testWidgets('a click on the sky does not move the reading screen', (
    tester,
  ) async {
    await pumpArrivedApp(tester);
    final topAtRest = tester.panelTop;

    final click = await tester.pressSky();
    await tester.pumpTicks(5);
    await click.up();
    await tester.pumpTicks(60);

    expect(tester.panelTop, topAtRest);
  });

  testWidgets('a drag anywhere on the Landing moves the reading screen out of '
      'view until the drag ends', (tester) async {
    await pumpArrivedApp(tester);
    for (final scrollOffset in [0.0, tester.landingEnd]) {
      tester.scrollTo(scrollOffset);
      await tester.pumpAndSettle();
      final topAtRest = tester.panelTop;

      final drag = await tester.pressSky();
      await drag.moveBy(const Offset(100, 0));
      await tester.pumpTicks(60);
      expect(
        tester.panelTop,
        atLeastNearly(wideWindow.height),
        reason: 'scrolled by $scrollOffset px',
      );

      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.panelTop, topAtRest);
    }
  });

  testWidgets('a drag that ends while the reading screen leaves does not stop '
      'it halfway', (tester) async {
    await pumpArrivedApp(tester);
    final topAtRest = tester.panelTop;

    final drag = await tester.pressSky();
    await tester.pumpTicks(28);
    expect(
      tester.panelTop,
      inExclusiveRange(topAtRest, wideWindow.height),
      reason: 'leaving',
    );
    await drag.up();
    await tester.pumpTicks(25);
    expect(tester.panelTop, atLeastNearly(wideWindow.height));

    await tester.pumpAndSettle();
    expect(tester.panelTop, topAtRest);
  });

  testWidgets('with reduced motion, a drag leaves the reading screen in its '
      'place', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpArrivedApp(tester);
    final topAtRest = tester.panelTop;

    final drag = await tester.pressSky();
    await drag.moveBy(const Offset(100, 0));
    await tester.pumpTicks(60);
    expect(tester.panelTop, topAtRest);

    await drag.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a scroll past the Landing brings the reading screen back '
      'before the scene loads', (tester) async {
    await pumpApp(tester);
    await tester.pump();
    final scrollOffset = tester.landingEnd + 1;

    tester.scrollTo(scrollOffset);
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.byType(AboutSection)).dy,
      nearlyEquals(tester.geometry!.sections.first.top - scrollOffset),
    );
  });

  testWidgets('a drag does not build the scroll script again', (tester) async {
    // At this size, the test fails if the measured offsets depend on the
    // reading screen's shift, even by a rounding error.
    await pumpArrivedApp(tester, window: const Size(1440, 877));
    final script = tester.container().read(scrollScriptProvider);

    final drag = await tester.pressSky();
    await drag.moveBy(const Offset(100, 0));
    await tester.pumpTicks(60);
    expect(tester.container().read(scrollScriptProvider), same(script));

    await drag.up();
    await tester.pumpAndSettle();
    expect(tester.container().read(scrollScriptProvider), same(script));
  });

  testWidgets('while the reading screen is out of view, the page reports the '
      'sections where they are at rest', (tester) async {
    await pumpApp(tester, loadsBlankScene: true);
    await tester.pump();
    final topsWhileAway = tester.sectionTops;

    await tester.loadScene();
    await tester.pumpAndSettle();

    expect(tester.sectionTops, topsWhileAway);
  });
}

extension on WidgetTester {
  double get panelTop => getTopLeft(find.byType(OpaqueSurface).first).dy;

  ReadingScreenGeometry? get geometry =>
      container().read(measuredReadingScreenGeometryProvider);

  List<double> get sectionTops => [
    for (final section in geometry!.sections) section.top,
  ];

  void scrollTo(double offset) =>
      container().read(pageScrollControllerProvider).jumpTo(offset);

  Future<TestGesture> pressSky() =>
      startGesture(const Offset(1000, 100), kind: PointerDeviceKind.mouse);

  Future<void> pumpTicks(int count) async {
    for (var tick = 0; tick < count; tick++) {
      await pump(const Duration(milliseconds: 16));
    }
  }
}
