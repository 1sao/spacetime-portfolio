import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:spacetime_portfolio/demos/app_demo.dart';
import 'package:spacetime_portfolio/demos/device_kind.dart';
import 'package:spacetime_portfolio/demos/loyalty/loyalty_demo.dart';
import 'package:spacetime_portfolio/telemetry/analytics.dart';
import 'package:spacetime_portfolio/ui/reading/app_demo/app_demo_view.dart';
import 'package:spacetime_portfolio/ui/theme.dart';
import 'package:spacetime_portfolio/viewport/window_size.dart';

import '../../../telemetry/fake_analytics.dart';

void main() {
  testWidgets('the demo view keeps its size when the demo builds', (
    tester,
  ) async {
    await _pump(
      tester,
      const AppDemoView(demo: _TextDemo(), placement: .aboveText),
    );
    final sizeBeforeBuild = tester.getSize(find.byType(AppDemoView));
    expect(find.text('Inside'), findsNothing);

    await tester.pump();

    expect(find.text('Inside'), findsOneWidget);
    expect(tester.getSize(find.byType(AppDemoView)), sizeBeforeBuild);
  });

  testWidgets('select all leaves out the text of an app demo', (tester) async {
    await _pump(
      tester,
      const SelectionArea(
        child: Column(
          children: [
            Text('Beside'),
            AppDemoView(demo: _TextDemo(), placement: .aboveText),
          ],
        ),
      ),
    );
    await tester.pump();

    tester
        .state<SelectableRegionState>(find.byType(SelectableRegion))
        .selectAll();
    await tester.pump();

    bool isSelected(String text) => tester
        .renderObject<RenderParagraph>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        )
        .selections
        .isNotEmpty;
    expect(isSelected('Beside'), isTrue);
    expect(isSelected('Inside'), isFalse);
    expect(isSelected('Note'), isFalse);
  });

  testWidgets(
    "an app demo's scroll views do not take the page's primary scroll "
    'controller',
    (tester) async {
      await _pump(
        tester,
        const AppDemoView(demo: _TextDemo(), placement: .aboveText),
      );
      await tester.pump();

      final pageController = PrimaryScrollController.of(
        tester.element(find.byType(AppDemoView)),
      );
      expect(pageController.hasClients, isFalse);
    },
  );

  testWidgets('a tap on the scale under the loyalty demo changes the brand '
      'of its app', (tester) async {
    await _pump(
      tester,
      const AppDemoView(demo: LoyaltyDemo(), placement: .aboveText),
    );
    await tester.pumpAndSettle();
    expect(find.text('Orion Pantry'), findsNothing);

    await tester.tap(find.text('Orion'));
    await tester.pumpAndSettle();

    expect(find.text('Orion Pantry'), findsOneWidget);
  });

  testWidgets('taps on a demo report one use of the demo', (tester) async {
    final analytics = FakeAnalytics();
    await _pump(
      tester,
      const AppDemoView(demo: _TextDemo(), placement: .aboveText),
      overrides: [analyticsProvider.overrideWithValue(analytics)],
    );
    await tester.pump();

    await tester.tap(find.text('Inside'));
    await tester.tap(find.text('Inside'));
    expect(analytics.shown, [
      {'event': 'mock', 'id': 'text', 'action': 'tap'},
    ]);
  });

  testWidgets("a scroll of an app's list reports a use of the demo, and a "
      'scroll of the page does not', (tester) async {
    final page = ScrollController();
    addTearDown(page.dispose);
    final analytics = FakeAnalytics();
    await _pumpListDemo(
      tester,
      page: page,
      overrides: [analyticsProvider.overrideWithValue(analytics)],
    );
    final events = analytics.events;

    await tester.drag(_listCard, const Offset(0, -100));
    await tester.pump();
    expect(analytics.shown, [
      {'event': 'mock', 'id': 'text', 'action': 'scroll'},
    ]);

    events.clear();
    page.jumpTo(100);
    await tester.pump();
    expect(events, isEmpty);
  });

  testWidgets('a swipe over a demo that scrolls the page reports no use of '
      'the demo', (tester) async {
    final page = ScrollController();
    addTearDown(page.dispose);
    final analytics = FakeAnalytics();
    await _pump(
      tester,
      const Column(
        children: [
          AppDemoView(demo: _TextDemo(), placement: .aboveText),
          SizedBox(height: 3000),
        ],
      ),
      page: page,
      overrides: [analyticsProvider.overrideWithValue(analytics)],
    );
    await tester.pump();

    await tester.drag(find.text('Inside'), const Offset(0, -300));
    await tester.pump();

    expect(page.offset, greaterThan(0));
    expect(analytics.events, isEmpty);
  });

  testWidgets("a drag past the end of an app's list moves the page with the "
      'finger', (tester) async {
    final page = ScrollController();
    addTearDown(page.dispose);
    await _pumpListDemo(tester, page: page);

    final finger = await tester.startGesture(tester.getCenter(_listCard));
    // The first move only starts the drag.
    await finger.moveBy(const Offset(0, -kDragSlopDefault));
    await finger.moveBy(const Offset(0, -_dragPastListEnd));
    final offsetPastListEnd = page.offset;
    await finger.moveBy(const Offset(0, -50));

    expect(page.offset - offsetPastListEnd, moreOrLessEquals(50));
    await finger.up();
  });

  testWidgets("a fling goes on to the page only if the app's list was at its "
      'end before the drag', (tester) async {
    final page = ScrollController();
    addTearDown(page.dispose);
    await _pumpListDemo(tester, page: page);
    Future<double> flingAndGetPageDistance() async {
      final offsetBefore = page.offset;
      await tester.fling(
        _listCard,
        const Offset(0, -_dragPastListEnd),
        _flingSpeed,
      );
      await tester.pumpAndSettle();
      return page.offset - offsetBefore;
    }

    expect(await flingAndGetPageDistance(), lessThan(_dragPastListEnd));
    expect(await flingAndGetPageDistance(), greaterThan(_dragPastListEnd));
  });

  testWidgets("a sideways drag past the end of an app's row leaves the page", (
    tester,
  ) async {
    final page = ScrollController();
    addTearDown(page.dispose);
    await _pumpListDemo(tester, page: page);

    await tester.drag(_rowCard, const Offset(-600, 0));
    await tester.pump();

    expect(page.offset, 0);
  });

  testWidgets("at the end of an app's list, only a swipe back reports a use "
      'of the demo', (tester) async {
    final page = ScrollController();
    addTearDown(page.dispose);
    final analytics = FakeAnalytics();
    await _pumpListDemo(
      tester,
      page: page,
      overrides: [analyticsProvider.overrideWithValue(analytics)],
    );
    final list = tester.state<ScrollableState>(
      find.ancestor(of: _listCard, matching: find.byType(Scrollable)).first,
    );
    list.position.jumpTo(list.position.maxScrollExtent);
    await tester.pump();

    await tester.drag(_listCard, const Offset(0, -100));
    await tester.pump();

    expect(page.offset, greaterThan(0));
    expect(analytics.events, isEmpty);

    await tester.drag(_listCard, const Offset(0, 100));
    await tester.pump();

    expect(analytics.shown, [
      {'event': 'mock', 'id': 'text', 'action': 'scroll'},
    ]);
  });
}

/// A phone that shows "Inside" on its screen, in a scroll view.
class _TextDemo extends AppDemo {
  const _TextDemo();

  @override
  String get id => 'text';

  @override
  DeviceKind get device => .phone;

  @override
  String get note => 'Note';

  @override
  String get semanticLabel => 'A phone';

  @override
  Widget buildScreen({required bool hasBeenSeen}) =>
      const SingleChildScrollView(child: Text('Inside'));
}

/// A phone with a list that is a little longer than its screen. The list
/// holds a row that scrolls sideways, and a card.
class _ListDemo extends _TextDemo {
  const _ListDemo();

  @override
  Widget buildScreen({required bool hasBeenSeen}) => ListView(
    children: const [
      SingleChildScrollView(
        scrollDirection: .horizontal,
        child: SizedBox(width: 500, height: 200, child: Text('Row')),
      ),
      SizedBox(height: 680, child: Center(child: Text('Card'))),
    ],
  );
}

final _rowCard = find.text('Row');
final _listCard = find.text('Card');

/// A drag longer than the distance that [_ListDemo]'s list can scroll.
const _dragPastListEnd = 200.0;

/// In pixels per second.
const _flingSpeed = 2000.0;

/// Pumps [_ListDemo] at the top of a page that is longer than the window.
/// Pumps once more, because a demo builds after the page's first frame.
Future<void> _pumpListDemo(
  WidgetTester tester, {
  required ScrollController page,
  List<Override> overrides = const [],
}) async {
  await _pump(
    tester,
    const Column(
      children: [
        AppDemoView(demo: _ListDemo(), placement: .aboveText),
        SizedBox(height: 3000),
      ],
    ),
    page: page,
    overrides: overrides,
  );
  await tester.pump();
}

/// Pumps [content] at the top of a page in a window 800 pixels wide, which
/// [page] scrolls.
Future<void> _pump(
  WidgetTester tester,
  Widget content, {
  ScrollController? page,
  List<Override> overrides = const [],
}) async {
  const window = WindowSize(width: 800, smallHeight: 2000, largeHeight: 2000);
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        windowSizeProvider.overrideWithBuild((_, _) => window),
        ...overrides,
      ],
      child: MaterialApp(
        theme: siteTheme(window.widthClass),
        home: SingleChildScrollView(
          controller: page,
          primary: false,
          child: content,
        ),
      ),
    ),
  );
}
