import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show kThemeAnimationDuration;
import 'package:spacetime_portfolio/providers.dart';
import 'package:spacetime_portfolio/scene/frame_loop.dart';
import 'package:spacetime_portfolio/scene/framing/landing_station.dart';
import 'package:spacetime_portfolio/scene/framing/scene_screen.dart';
import 'package:spacetime_portfolio/scene/page_scroll.dart';
import 'package:spacetime_portfolio/scene/pixel_art/pixel_art.dart';
import 'package:spacetime_portfolio/scene/render/layered_scene_renderer.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_detail.dart';
import 'package:spacetime_portfolio/scene/render/opaque_surface.dart';
import 'package:spacetime_portfolio/scene/render/rects_outside.dart';
import 'package:spacetime_portfolio/scene/scene_view.dart';
import 'package:spacetime_portfolio/scene/shots/cursor_position.dart';
import 'package:spacetime_portfolio/scene/shots/landing_drag_shot_decorator_provider.dart';
import 'package:spacetime_portfolio/space/scroll/landing_drag_shot_decorator.dart';
import 'package:spacetime_portfolio/space/system/system.dart';
import 'package:spacetime_portfolio/ui/reading/entry.dart';
import 'package:spacetime_portfolio/ui/reading/heading.dart';
import 'package:spacetime_portfolio/ui/reading_screen.dart';
import 'package:spacetime_portfolio/ui/sections/about_section.dart';
import 'package:spacetime_portfolio/viewport/lifecycle_resumed.dart';
import 'package:spacetime_portfolio/viewport/window_size.dart';
import 'package:vector_math/vector_math_64.dart' show Vector2, Vector3;

import '../matchers.dart';
import '../pump_app.dart';
import '../site_fonts.dart';

void main() {
  setUpAll(loadSiteFonts);

  testWidgets('the scene and the Landing keep their sizes while the '
      "window's height changes with the address bar", (tester) async {
    const window = WindowSize(width: 400, smallHeight: 700, largeHeight: 780);
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    await pumpApp(
      tester,
      overrides: [
        windowSizeProvider.overrideWithBuild((ref, notifier) => window),
      ],
    );

    Future<(Rect, double)> sizesAt(double windowHeight) async {
      tester.view.physicalSize = Size(window.width, windowHeight);
      await tester.pump();
      return (
        tester.getRect(find.byType(SceneView)),
        tester.getTopLeft(find.byType(ReadingScreen)).dy,
      );
    }

    expect(
      await sizesAt(window.largeHeight),
      await sizesAt(window.smallHeight),
    );
  });

  testWidgets('on the Landing, the hole and every body are whole in the '
      'window and above the reading screen', (tester) async {
    const sideways = Size(844, 390);
    const windows = [
      Size(1600, 1000),
      Size(1280, 720),
      Size(2560, 900),
      Size(840, 800),
      Size(839, 800),
      Size(600, 800),
      narrowWindow,
      sideways,
    ];
    await pumpApp(tester, window: windows.first, fakeBodies: false);

    for (final window in windows) {
      tester.view.physicalSize = window;
      await tester.pump();
      final reason = '${window.width}x${window.height}';
      final container = tester.container();
      final camera = container.read(landingStationProvider).cameraAt(0);
      final screen = container.read(sceneScreenProvider);
      final readingScreenTop = tester.getTopLeft(find.byType(ReadingScreen)).dy;

      for (final (center, reach) in [
        (Vector3.zero(), holeShadowRadius),
        for (final body in bodies.values) (body.positionAt(0), body.reach),
      ]) {
        final pixel = camera.project(center, screen)!;
        final radius = camera.projectedRadius(center, reach);
        expect(pixel.x - radius, greaterThan(0), reason: reason);
        expect(pixel.x + radius, lessThan(window.width), reason: reason);
        expect(pixel.y - radius, greaterThanOrEqualTo(0), reason: reason);
        expect(pixel.y + radius, lessThan(readingScreenTop), reason: reason);
      }
    }
  });

  testWidgets('each word of the headings fits on one line, in the narrowest '
      'window of each width class', (tester) async {
    await pumpApp(tester);
    for (final width in [320.0, 600.0, 840.0, 1200.0]) {
      tester.view.physicalSize = Size(width, 800);
      // The theme animates to the width class's type sizes.
      await tester.pump();
      await tester.pump(kThemeAnimationDuration);

      for (final heading in tester.renderObjectList<RenderParagraph>(
        find.descendant(
          of: find.byType(Heading),
          matching: find.byType(RichText),
        ),
      )) {
        expect(
          heading.getMinIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(heading.constraints.maxWidth),
          reason: '"${heading.text.toPlainText()}" at $width px',
        );
      }
    }
  });

  group('after a scroll', () {
    const scrollOffset = 300.0;
    const windows = {'a panel': wideWindow, 'cards': narrowWindow};

    Future<void> pumpAndScroll(
      WidgetTester tester,
      Size window, {
      required bool isLifecycleResumed,
    }) async {
      await pumpApp(
        tester,
        window: window,
        fakeBodies: false,
        loadsBlankScene: true,
        isLifecycleResumed: isLifecycleResumed,
        // So that the scene is one layer, the hole's.
        overrides: [bodiesProvider.overrideWithValue(const {})],
      );
      // The scene's shaders load outside the test's fake time.
      await tester.runAsync(
        () => tester.container().read(
          layeredSceneRendererProvider(SceneDetail.full).future,
        ),
      );
      await tester.pump();
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(scrollOffset);
      await tester.pump();
    }

    Finder scenePainting() => find.descendant(
      of: find.byType(SceneView),
      matching: find.byType(CustomPaint),
    );

    /// The rectangles that the scene draws, in the screen's logical pixels.
    /// A set, because the stars and the hole's layer draw the same ones.
    Set<Rect> drawnRectsOnScreen() {
      final drawn = <Rect>{};
      expect(
        scenePainting(),
        paints..everything((method, arguments) {
          if (method == #drawRect) {
            final rect = arguments.first as Rect;
            drawn.add(rect.topLeft * artPixelSize & rect.size * artPixelSize);
          }
          return true;
        }),
      );
      return drawn;
    }

    for (final MapEntry(key: name, value: window) in windows.entries) {
      testWidgets('with $name, the running scene is drawn only outside the '
          "opaque surfaces' inner rectangles", (tester) async {
        await pumpAndScroll(tester, window, isLifecycleResumed: true);
        final hiddenRects = [
          for (final surface in tester.widgetList<OpaqueSurface>(
            find.byType(OpaqueSurface),
          ))
            tester
                .getRect(find.byWidget(surface))
                .deflate(surface.borderRadius.topLeft.x),
        ];
        final scene = tester.getRect(find.byType(SceneView));
        final parts = scene.rectsOutside(hiddenRects);
        expect(parts.length, greaterThan(1));

        final drawn = drawnRectsOnScreen();
        expect(drawn, hasLength(parts.length));
        expect(
          drawn.reduce((a, b) => a.expandToInclude(b)),
          predicate<Rect>((bounds) => bounds.covers(scene)),
        );
        for (final rect in drawn) {
          for (final hidden in hiddenRects) {
            // The scene reaches one art pixel into a hidden rectangle, so
            // that no gap shows at its edge.
            expect(rect.overlaps(hidden.deflate(artPixelSize)), isFalse);
          }
        }
      });
    }

    testWidgets('the scene that stands still is drawn in full', (tester) async {
      await pumpAndScroll(
        tester,
        windows['a panel']!,
        isLifecycleResumed: false,
      );
      final scene = tester.getRect(find.byType(SceneView));
      final drawn = drawnRectsOnScreen();
      expect(drawn, hasLength(1));
      expect(drawn.single.covers(scene), isTrue);
    });
  });

  group('the reading screen below the Landing', () {
    ScrollPosition position(WidgetTester tester) =>
        tester.state<ScrollableState>(find.byType(Scrollable).first).position;

    Future<void> scrollTo(WidgetTester tester, double offset) async {
      position(tester).jumpTo(offset);
      await tester.pump();
    }

    testWidgets('a tap on it scrolls until About is 40 px below the '
        "window's top, while the Landing shows", (tester) async {
      await pumpArrivedApp(tester);

      await tester.tapAt(tester.getCenter(_greeting));
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(_greeting).dy, moreOrLessEquals(40));
    });

    testWidgets('while a tap on it scrolls to About, the scene knows where '
        'the scroll ends', (tester) async {
      await pumpArrivedApp(tester);

      await tester.tapAt(tester.getCenter(_greeting));
      await tester.pump(const Duration(milliseconds: 100));
      final destination = tester
          .container()
          .read(pageScrollControllerProvider)
          .pendingDestination
          .value;

      expect(destination, isNotNull);

      await tester.pumpAndSettle();

      expect(position(tester).pixels, destination);
      expect(
        tester
            .container()
            .read(pageScrollControllerProvider)
            .pendingDestination
            .value,
        isNull,
      );
    });

    testWidgets('a tap on the sky beside the panel does nothing', (
      tester,
    ) async {
      await pumpArrivedApp(tester);

      final heading = tester.getCenter(_greeting);
      await tester.tapAt(Offset(1200, heading.dy));
      await tester.pumpAndSettle();

      expect(position(tester).pixels, 0);
    });

    testWidgets("a tap does nothing once the scene leaves the Landing's "
        'station', (tester) async {
      await pumpArrivedApp(tester);
      final offset = tester.landingEnd + 1;

      await scrollTo(tester, offset);
      await tester.tapAt(tester.getCenter(_greeting));
      await tester.pumpAndSettle();

      expect(position(tester).pixels, offset);
    });

    testWidgets("a drag selects no text while the Landing's station shows, "
        'and selects text once the scene leaves it', (tester) async {
      await pumpArrivedApp(tester);
      final end = tester.landingEnd;

      for (final (offset, isSelected) in [
        (0.0, false),
        (end, false),
        (end + 1, true),
      ]) {
        await scrollTo(tester, offset);
        final heading = tester.getRect(_greeting);
        final drag = await tester.startGesture(
          heading.centerLeft + const Offset(2, 0),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await drag.moveTo(heading.centerRight - const Offset(2, 0));
        await tester.pump();
        await drag.up();
        await tester.pump();
        expect(
          tester.selectedParagraphs,
          isSelected ? isNotEmpty : isEmpty,
          reason: 'at $offset px',
        );
      }
    });
  });

  group('a drag on the Landing', () {
    Future<double> orbitTimeAddedByDrag(
      WidgetTester tester, {
      required Offset Function() from,
      PointerDeviceKind kind = PointerDeviceKind.mouse,
      bool isLifecycleResumed = true,
    }) async {
      await pumpApp(tester, isLifecycleResumed: isLifecycleResumed);
      await tester.pump();
      double orbitTime() => tester
          .container()
          .read(frameSnapshotListenableProvider)
          .value
          .clocks
          .orbitTime;
      final before = orbitTime();

      final drag = await tester.startGesture(from(), kind: kind);
      for (var step = 0; step < 10; step++) {
        await drag.moveBy(const Offset(20, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final added = orbitTime() - before;
      await drag.up();
      return added;
    }

    testWidgets('on the sky moves time', (tester) async {
      expect(
        await orbitTimeAddedByDrag(tester, from: () => const Offset(1000, 100)),
        greaterThan(0),
      );
    });

    testWidgets('moves time while the app is not resumed', (tester) async {
      expect(
        await orbitTimeAddedByDrag(
          tester,
          from: () => const Offset(1000, 100),
          isLifecycleResumed: false,
        ),
        greaterThan(0),
      );
    });

    testWidgets('sideways by touch moves time', (tester) async {
      expect(
        await orbitTimeAddedByDrag(
          tester,
          from: () => const Offset(1000, 100),
          kind: PointerDeviceKind.touch,
        ),
        greaterThan(0),
      );
    });

    testWidgets('a vertical touch swipe scrolls the page', (tester) async {
      await pumpApp(tester);
      await tester.pump();

      await tester.dragFrom(
        const Offset(1000, 300),
        const Offset(0, -200),
        kind: PointerDeviceKind.touch,
      );
      await tester.pump();

      expect(
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .pixels,
        greaterThan(0),
      );
    });

    LandingDragShotDecorator dragOf(WidgetTester tester) =>
        tester.container().read(landingDragShotDecoratorProvider);

    testWidgets('a press with no move ends on release', (tester) async {
      await pumpApp(tester, isLifecycleResumed: true);
      await tester.pump();

      final press = await tester.startGesture(
        const Offset(1000, 100),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump(const Duration(milliseconds: 16));

      expect(dragOf(tester).isTickNeeded.value, isTrue);

      await press.up();
      for (var step = 0; step < 240; step++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(dragOf(tester).isTickNeeded.value, isFalse);
    });

    testWidgets("works until the scene leaves the Landing's station", (
      tester,
    ) async {
      await pumpApp(tester, isLifecycleResumed: true);
      await tester.pump();
      final end = tester.landingEnd;

      for (final (offset, isWorking) in [(end, true), (end + 1, false)]) {
        tester.container().read(pageScrollControllerProvider).jumpTo(offset);
        await tester.pump();
        final drag = await tester.startGesture(
          const Offset(1000, 100),
          kind: PointerDeviceKind.mouse,
        );
        await drag.moveBy(const Offset(40, 0));
        await tester.pump(const Duration(milliseconds: 16));

        expect(
          dragOf(tester).isTickNeeded.value,
          isWorking,
          reason: 'at $offset px',
        );

        await drag.up();
        for (var step = 0; step < 240; step++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }
    });

    testWidgets('ends when the page scrolls under it', (tester) async {
      await pumpApp(tester, isLifecycleResumed: true);
      await tester.pump();

      final drag = await tester.startGesture(
        const Offset(1000, 100),
        kind: PointerDeviceKind.mouse,
      );
      await drag.moveBy(const Offset(40, 0));
      await tester.pump(const Duration(milliseconds: 16));
      tester
          .container()
          .read(pageScrollControllerProvider)
          .jumpTo(tester.landingEnd + 1);
      for (var step = 0; step < 240; step++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(dragOf(tester).isTickNeeded.value, isFalse);

      await drag.up();
    });

    testWidgets('ends when the app stops being resumed', (tester) async {
      await pumpApp(tester, isLifecycleResumed: true);
      await tester.pump();

      final drag = await tester.startGesture(
        const Offset(1000, 100),
        kind: PointerDeviceKind.mouse,
      );
      await drag.moveBy(const Offset(40, 0));
      await tester.pump(const Duration(milliseconds: 16));
      tester.container().read(isLifecycleResumedProvider.notifier).state =
          false;
      await tester.pumpAndSettle();

      expect(dragOf(tester).isTickNeeded.value, isFalse);

      await drag.up();
    });

    testWidgets('on the reading screen does not move time', (tester) async {
      expect(
        await orbitTimeAddedByDrag(
          tester,
          from: () => tester.getCenter(_greeting),
        ),
        0,
      );
    });
  });

  group('the keyboard focus', () {
    testWidgets('from the Landing, Tab goes to a control of the first entry '
        'and scrolls it into view', (tester) async {
      await pumpApp(tester);
      await tester.pump();

      await tester.pressTab();

      expect(tester.isFocusIn(find.byType(Entry).first), isTrue);
      expect(tester.focusedRect.top, atLeastNearly(0));
      expect(tester.focusedRect.bottom, atMostNearly(wideWindow.height));
    });

    testWidgets('Tab scrolls up to a control that the visitor has scrolled '
        'past', (tester) async {
      await pumpApp(tester);
      await tester.pump();
      tester.pagePosition.jumpTo(tester.pagePosition.maxScrollExtent);
      await tester.pumpAndSettle();

      await tester.pressTab();

      expect(tester.isFocusIn(find.byType(Entry).first), isTrue);
      expect(tester.focusedRect.top, atLeastNearly(0));
      expect(tester.focusedRect.bottom, atMostNearly(wideWindow.height));
    });

    testWidgets('Tab past the last link leaves the page, and the next Tab '
        'starts at the Landing', (tester) async {
      await pumpApp(tester);
      await tester.pump();
      while (!tester.isFocused('Privacy')) {
        await tester.pressTab();
      }

      await tester.pressTab();

      expect(FocusManager.instance.primaryFocus, isA<FocusScopeNode>());
      expect(tester.pagePosition.pixels, 0);

      await tester.pressTab();

      expect(tester.isFocused('ABOUT ME'), isTrue);
    });
  });

  group('the cursor', () {
    Vector2? cursorOf(WidgetTester tester) =>
        tester.container().read(cursorPositionProvider).value;

    testWidgets('a mouse sets its position on the window, as a fraction of '
        'its size, and clears it when it leaves', (tester) async {
      await pumpApp(tester);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(640, 200));
      await mouse.moveTo(const Offset(960, 600));
      await tester.pump();

      expect(cursorOf(tester), Vector2(0.75, 0.75));

      await mouse.removePointer();
      await tester.pump();

      expect(cursorOf(tester), isNull);
    });

    testWidgets('a touch does not set it', (tester) async {
      await pumpApp(tester);
      await tester.dragFrom(
        const Offset(960, 600),
        const Offset(-40, 0),
        kind: PointerDeviceKind.touch,
      );
      await tester.pump();

      expect(cursorOf(tester), isNull);
    });
  });
}

final _greeting = find.descendant(
  of: find.byType(AboutSection),
  matching: find.byType(Heading),
);

extension on WidgetTester {
  List<RenderParagraph> get selectedParagraphs => [
    for (final paragraph in renderObjectList<RenderParagraph>(
      find.byType(RichText),
    ))
      if (paragraph.selections.isNotEmpty) paragraph,
  ];

  ScrollPosition get pagePosition =>
      container().read(pageScrollControllerProvider).position;

  Future<void> pressTab() async {
    await sendKeyEvent(LogicalKeyboardKey.tab);
    await pumpAndSettle();
  }

  Rect get focusedRect => FocusManager.instance.primaryFocus!.rect;

  bool isFocused(String controlName) =>
      Focus.of(element(find.text(controlName))).hasPrimaryFocus;

  bool isFocusIn(Finder finder) {
    final ancestor = element(finder);
    var isIn = false;
    FocusManager.instance.primaryFocus!.context!.visitAncestorElements((it) {
      isIn = it == ancestor;
      return !isIn;
    });
    return isIn;
  }
}

extension on Rect {
  bool covers(Rect other) =>
      left <= other.left &&
      top <= other.top &&
      right >= other.right &&
      bottom >= other.bottom;
}
