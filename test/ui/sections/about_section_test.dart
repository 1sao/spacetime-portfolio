import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/ui/reading/playground/logo_pile_view.dart';
import 'package:spacetime_portfolio/ui/reading/playground/overflow_hit_area.dart';
import 'package:spacetime_portfolio/ui/reading/playground/tech_logos.dart';
import 'package:spacetime_portfolio/ui/reading/portrait.dart';
import 'package:spacetime_portfolio/ui/sections/about_section.dart';
import 'package:spacetime_portfolio/ui/theme.dart';
import 'package:spacetime_portfolio/viewport/window_size.dart';

import '../../pump_app.dart';
import '../../site_fonts.dart';

void main() {
  setUpAll(loadSiteFonts);

  testWidgets('a logo cannot be dragged over the text', (tester) async {
    final paragraph = Text(
      'text ' * 250,
      style: const TextStyle(fontSize: 18, height: 1.6),
    );
    await tester.pumpFallenLogosBeside(paragraph);
    final text = tester.getRect(find.byWidget(paragraph));

    final drag = await tester.startGesture(tester.getCenter(_logo));
    await drag.moveTo(text.centerRight + const Offset(50, 0));
    await tester.pumpFor(const Duration(seconds: 1));
    await drag.moveTo(text.center);
    await tester.pumpFor(const Duration(seconds: 1));

    expect(
      tester.getCenter(_logo).dx,
      inExclusiveRange(text.center.dx + 100, text.right + 50),
    );
    await drag.up();
  });

  testWidgets('a scroll makes the logos hop only while they are in view', (
    tester,
  ) async {
    await tester.pumpFallenLogos();
    final inView = tester.scroll.pixels;
    final start = tester.centerInPlayArea;

    await tester.scrollBy(200);
    await tester.pumpFor(const Duration(milliseconds: 100));
    expect(tester.centerInPlayArea.dy, lessThan(start.dy - 5));

    await tester.pumpFor(const Duration(seconds: 5));
    tester.scroll.jumpTo(inView + 3000);
    await tester.pumpFor(const Duration(seconds: 5));
    final rest = tester.centerInPlayArea;
    await tester.scrollBy(200);
    await tester.pumpFor(const Duration(milliseconds: 100));
    expect(tester.centerInPlayArea, rest);
  });

  testWidgets('a held logo stays under the pointer when the page scrolls', (
    tester,
  ) async {
    await tester.pumpFallenLogosInEmptySection();
    final photo = tester.getRect(find.byType(Portrait));
    final drag = await tester.startGesture(tester.getCenter(_logo));
    // Between the photo and the pile, with room for the scroll.
    await drag.moveTo(photo.bottomCenter + const Offset(0, 50));
    await tester.pumpFor(const Duration(seconds: 1));
    final held = tester.getCenter(_logo);

    await tester.scrollBy(60);
    await tester.pumpFor(const Duration(seconds: 1));
    expect((tester.getCenter(_logo) - held).distance, lessThan(5));
    await drag.up();
  });

  testWidgets('with reduced motion, the logos lie at rest before they come '
      'into view', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpApp(tester, window: const Size(1440, 900));
    await tester.pump();
    expect(tester.centerInPlayArea.dy, greaterThan(100));
  });

  testWidgets("a logo in the panel's margin can be grabbed", (tester) async {
    await tester.pumpFallenLogos();
    final drag = await tester.startGesture(tester.getCenter(_logo));
    await drag.moveTo(tester.playArea.bottomRight - const Offset(22, 200));
    await tester.pumpFor(const Duration(seconds: 1));
    final logo = tester.getCenter(_logo);

    expect(
      logo.dx,
      greaterThan(tester.getRect(find.byType(AboutSection)).right),
    );
    expect(tester.hitsLogo(logo), isTrue);
    await drag.up();
  });

  testWidgets('a logo that is stuck beside the divider can be grabbed under '
      'it', (tester) async {
    await tester.pumpFallenLogosInEmptySection();
    final playArea = tester.playArea;

    final drag = await tester.startGesture(tester.getCenter(_logo));
    for (final fromCorner in const [
      // Over the other logos, which can block the way to the corner.
      Offset(300, -200),
      Offset(22, -200),
      Offset(22, 200),
    ]) {
      await drag.moveTo(playArea.bottomLeft + fromCorner);
      await tester.pumpFor(const Duration(seconds: 1));
    }
    await drag.up();
    await tester.pumpFor(const Duration(seconds: 5));

    final underDivider = [
      for (var x = playArea.left; x < playArea.left + 40; x++)
        Offset(x, playArea.bottom + 5),
    ];
    expect(underDivider.where(tester.hitsLogo), isNotEmpty);
  });
}

/// Android's logo reaches the deepest into the gap.
final _logo = find.byWidgetPredicate(
  (widget) => widget is TechLogoImage && widget.logo == TechLogo.android,
);

final _grabbable = find
    .ancestor(of: _logo, matching: find.byType(RawGestureDetector))
    .first;

const _margin = 40.0;

extension on WidgetTester {
  Future<void> pumpFallenLogos() async {
    await pumpApp(this, window: const Size(1440, 900));
    await pump();
    scroll.jumpTo(playArea.bottom - 700);
    await pumpFor(const Duration(seconds: 20));
  }

  ScrollPosition get scroll =>
      state<ScrollableState>(find.byType(Scrollable).first).position;

  Future<void> scrollBy(double distance) async {
    unawaited(
      scroll.animateTo(
        scroll.pixels + distance,
        duration: const Duration(milliseconds: 300),
        curve: Curves.linear,
      ),
    );
    await pumpFor(const Duration(milliseconds: 300));
  }

  Offset get centerInPlayArea => getCenter(_logo) - playArea.topLeft;

  Rect get playArea {
    final pile = getRect(find.byType(LogoPileView));
    return .fromLTRB(
      pile.left,
      pile.top,
      pile.right,
      pile.bottom - LogoPileView.heightBelowFloor,
    );
  }

  Future<void> pumpFallenLogosInEmptySection() =>
      pumpFallenLogosBeside(const SizedBox(height: 600));

  Future<void> pumpFallenLogosBeside(Widget text) async {
    const window = WindowSize(width: 1440, smallHeight: 900, largeHeight: 900);
    view
      ..physicalSize = const Size(1440, 900)
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
    await pumpWidget(
      ProviderScope(
        overrides: [windowSizeProvider.overrideWithBuild((_, _) => window)],
        child: MaterialApp(
          theme: siteTheme(window.widthClass),
          home: SingleChildScrollView(
            padding: const .all(_margin),
            child: OverflowHitArea(
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  AboutPlayArea(margins: const .all(_margin), text: text),
                  const SizedBox(height: 900),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await pumpFor(const Duration(seconds: 20));
  }

  Future<void> pumpFor(Duration duration) async {
    const tick = Duration(milliseconds: 16);
    for (var time = Duration.zero; time < duration; time += tick) {
      await pump(tick);
    }
  }

  bool hitsLogo(Offset position) =>
      hitTestOnBinding(position).path
          .any((entry) => entry.target == renderObject(_grabbable));
}
