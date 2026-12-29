import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/ui/smooth_wheel_scroll.dart';

void main() {
  testWidgets('a mouse wheel notch moves the page over several frames', (
    tester,
  ) async {
    final page = await _pumpPage(tester);

    await _scroll(tester, by: 100);
    await tester.pump(const Duration(milliseconds: 50));
    expect(page.offset, inExclusiveRange(0, 100));

    await tester.pumpAndSettle();
    expect(page.offset, 100);
  });

  testWidgets('quick mouse wheel notches add up', (tester) async {
    final page = await _pumpPage(tester);

    await _scroll(tester, by: 100);
    await tester.pump(const Duration(milliseconds: 50));
    await _scroll(tester, by: 100);
    await tester.pumpAndSettle();

    expect(page.offset, 200);
  });

  testWidgets('the page moves while a notch comes in every frame', (
    tester,
  ) async {
    final page = await _pumpPage(tester);

    for (var i = 0; i < 20; i++) {
      await _scroll(
        tester,
        by: 10,
        frameTime: const Duration(milliseconds: 16),
      );
    }
    expect(page.offset, inExclusiveRange(50, 200));

    await tester.pumpAndSettle();
    expect(page.offset, 200);
  });

  testWidgets('a trackpad event with the kind of a mouse scrolls the page at '
      'once', (tester) async {
    final page = await _pumpPage(
      tester,
      isCurrentEventFromTrackpad: () => true,
    );

    await _scroll(tester, by: 100);

    expect(page.offset, 100);
  });

  testWidgets('a trackpad event stops the motion of a notch', (tester) async {
    var isTrackpadEvent = false;
    final page = await _pumpPage(
      tester,
      isCurrentEventFromTrackpad: () => isTrackpadEvent,
    );

    await _scroll(tester, by: 100);
    await tester.pump(const Duration(milliseconds: 50));
    final offsetInMotion = page.offset;
    isTrackpadEvent = true;
    await _scroll(tester, by: 5);
    await tester.pumpAndSettle();

    expect(page.offset, offsetInMotion + 5);
  });

  testWidgets('a trackpad scrolls the page at once', (tester) async {
    final page = await _pumpPage(tester);

    await _scroll(tester, by: 100, kind: PointerDeviceKind.trackpad);

    expect(page.offset, 100);
  });

  testWidgets(
    'when the browser reports a trackpad as a mouse, a quick series of events '
    'scrolls the page at once',
    (tester) async {
      final page = await _pumpPage(tester, countsQuickEventsAsTrackpad: true);

      await _scroll(tester, by: 10, timeStamp: Duration.zero);
      await _scroll(
        tester,
        by: 10,
        timeStamp: const Duration(milliseconds: 16),
      );

      expect(page.offset, 20);
    },
  );

  testWidgets(
    'when the browser reports a trackpad as a mouse, a notch after a pause '
    'moves the page over several frames',
    (tester) async {
      final page = await _pumpPage(tester, countsQuickEventsAsTrackpad: true);

      await _scroll(tester, by: 100, timeStamp: Duration.zero);
      await tester.pumpAndSettle();
      await _scroll(tester, by: 100, timeStamp: const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 50));
      expect(page.offset, inExclusiveRange(100, 200));

      await tester.pumpAndSettle();
      expect(page.offset, 200);
    },
  );

  testWidgets(
    'a notch scrolls an inner scroll view, and at its end, the page',
    (tester) async {
      final inner = ScrollController();
      addTearDown(inner.dispose);
      final page = await _pumpPage(
        tester,
        top: SizedBox(
          height: 200,
          child: SingleChildScrollView(
            controller: inner,
            child: SmoothWheelScroll(
              countsQuickEventsAsTrackpad: false,
              isCurrentEventFromTrackpad: () => false,
              child: const SizedBox(width: double.infinity, height: 300),
            ),
          ),
        ),
      );

      await _scroll(tester, by: 100);
      await tester.pumpAndSettle();
      expect(inner.offset, 100);
      expect(page.offset, 0);

      await _scroll(tester, by: 100);
      await tester.pumpAndSettle();
      expect(inner.offset, 100);
      expect(page.offset, 100);
    },
  );

  testWidgets('a notch ends at its target while the page grows', (
    tester,
  ) async {
    final topHeight = ValueNotifier(0.0);
    addTearDown(topHeight.dispose);
    final page = await _pumpPage(
      tester,
      top: ValueListenableBuilder(
        valueListenable: topHeight,
        builder: (_, height, _) => SizedBox(height: height),
      ),
    );

    await _scroll(tester, by: 100);
    await tester.pump(const Duration(milliseconds: 50));
    topHeight.value = 400;
    await tester.pumpAndSettle();

    expect(page.offset, 100);
  });

  testWidgets('with reduced motion, a notch scrolls the page at once', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    final page = await _pumpPage(tester);

    await _scroll(tester, by: 100);

    expect(page.offset, 100);
  });

  testWidgets('a notch scrolls a NestedScrollView at once', (tester) async {
    final outer = ScrollController();
    addTearDown(outer.dispose);
    await _pumpWindow(
      tester,
      NestedScrollView(
        controller: outer,
        headerSliverBuilder: (_, _) => [
          const SliverToBoxAdapter(child: SizedBox(height: 200)),
        ],
        body: SingleChildScrollView(
          child: SmoothWheelScroll(
            countsQuickEventsAsTrackpad: false,
            isCurrentEventFromTrackpad: () => false,
            child: const SizedBox(width: double.infinity, height: 1600),
          ),
        ),
      ),
    );

    await _scroll(tester, by: 100);

    expect(outer.offset, 100);
  });
}

bool _isNeverTrackpad() => false;

/// Pumps a page that is taller than the window, with [top] at its top.
Future<ScrollController> _pumpPage(
  WidgetTester tester, {
  Widget top = const SizedBox.shrink(),
  bool countsQuickEventsAsTrackpad = false,
  bool Function() isCurrentEventFromTrackpad = _isNeverTrackpad,
}) async {
  final page = ScrollController();
  addTearDown(page.dispose);
  await _pumpWindow(
    tester,
    SingleChildScrollView(
      controller: page,
      child: SmoothWheelScroll(
        countsQuickEventsAsTrackpad: countsQuickEventsAsTrackpad,
        isCurrentEventFromTrackpad: isCurrentEventFromTrackpad,
        child: Column(children: [top, const SizedBox(height: 1600)]),
      ),
    ),
  );
  return page;
}

/// Pumps [content] in a window 400 pixels wide and 600 pixels high.
Future<void> _pumpWindow(WidgetTester tester, Widget content) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    Directionality(textDirection: TextDirection.ltr, child: content),
  );
}

/// Scrolls with the pointer 100 pixels below the top of the window, and
/// pumps one frame, [frameTime] after the previous one.
Future<void> _scroll(
  WidgetTester tester, {
  required double by,
  PointerDeviceKind kind = PointerDeviceKind.mouse,
  Duration timeStamp = Duration.zero,
  Duration frameTime = Duration.zero,
}) async {
  tester.binding.handlePointerEvent(
    PointerScrollEvent(
      timeStamp: timeStamp,
      position: const Offset(200, 100),
      scrollDelta: Offset(0, by),
      kind: kind,
    ),
  );
  await tester.pump(frameTime);
}
