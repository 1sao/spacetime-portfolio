import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/demos/app_demo.dart';
import 'package:spacetime_portfolio/demos/device_kind.dart';
import 'package:spacetime_portfolio/ui/reading/body_text.dart';
import 'package:spacetime_portfolio/ui/reading/entry.dart';
import 'package:spacetime_portfolio/ui/reading/follow_scroll.dart';
import 'package:spacetime_portfolio/ui/theme.dart';

void main() {
  group('the child', () {
    testWidgets('follows the scroll, takes taps where it is drawn, and stops '
        "at the row's bottom", (tester) async {
      var tapCount = 0;
      final page = await _pumpPage(tester, [
        _row(childHeight: 300, onTap: () => tapCount++),
      ]);
      expect(_childTop(tester), _rowTop);

      page.jumpTo(900);
      await tester.pump();
      final followingTop = _childTop(tester);
      expect(followingTop, inInclusiveRange(0, _windowHeight - 300));
      await tester.tapAt(Offset(50, followingTop + 299));
      expect(tapCount, 1);

      page.jumpTo(1000);
      await tester.pump();
      expect(_childTop(tester), followingTop);

      page.jumpTo(1400);
      await tester.pump();
      expect(_childTop(tester), _rowTop + _rowHeight - 300 - 1400);
    });

    testWidgets('scrolls with the page if it is taller than the window', (
      tester,
    ) async {
      final page = await _pumpPage(tester, [
        _row(childHeight: _windowHeight + 1),
      ]);

      page.jumpTo(550);
      await tester.pump();

      expect(_childTop(tester), _rowTop - 550);
    });

    testWidgets('moves without a scroll when the window gets too low for it', (
      tester,
    ) async {
      final page = await _pumpPage(tester, [_row(childHeight: 300)]);
      page.jumpTo(900);
      await tester.pump();

      tester.view.physicalSize = const Size(_windowWidth, 299);
      await tester.pump();

      expect(_childTop(tester), _rowTop - 900);
    });
  });

  testWidgets('a demo is seen after one jump into the middle of its text', (
    tester,
  ) async {
    final page = await _pumpPage(tester, [_entry(paragraphCount: 8)]);

    page.jumpTo(_rowTop + 700);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.text('Seen'), findsOne);
  });

  testWidgets('a screen reader reads all the text of an entry before a demo on '
      'its right, also after a scroll', (tester) async {
    final page = await _pumpPage(tester, [_entry(paragraphCount: 3)]);
    final textThenDemo = [
      'Title',
      'Details',
      startsWith('Paragraph 1.'),
      startsWith('Paragraph 2.'),
      startsWith('Paragraph 3.'),
      'A phone',
      'Note',
    ];
    Iterable<String> readLabels() => tester.semantics
        .simulatedAccessibilityTraversal()
        .map((node) => node.label);
    expect(readLabels(), textThenDemo);

    page.jumpTo(_rowTop + 300);
    await tester.pump();
    expect(readLabels(), textThenDemo);
  });
}

const _windowWidth = 1440.0;
const _windowHeight = 900.0;
const _rowTop = 500.0;
const _rowHeight = 1000.0;
const _childKey = Key('child');

double _childTop(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(_childKey)).dy;

Widget _row({required double childHeight, VoidCallback? onTap}) => Row(
  crossAxisAlignment: .start,
  children: [
    FollowScroll(
      child: GestureDetector(
        behavior: .opaque,
        onTap: onTap,
        child: SizedBox(key: _childKey, width: 100, height: childHeight),
      ),
    ),
    const SizedBox(height: _rowHeight),
  ],
);

Widget _entry({required int paragraphCount}) => Entry(
  title: 'Title',
  details: 'Details',
  demo: const _SeenDemo(),
  children: [
    for (var i = 1; i <= paragraphCount; i++) BodyText('Paragraph $i. ' * 100),
  ],
);

/// Pumps a page with [children] below [_rowTop].
Future<ScrollController> _pumpPage(
  WidgetTester tester,
  List<Widget> children,
) async {
  tester.view
    ..physicalSize = const Size(_windowWidth, _windowHeight)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final page = ScrollController();
  addTearDown(page.dispose);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: siteTheme(.large),
        home: Scaffold(
          body: SingleChildScrollView(
            controller: page,
            padding: const .only(top: _rowTop, bottom: 2000),
            child: SizedBox(width: 800, child: Column(children: children)),
          ),
        ),
      ),
    ),
  );
  return page;
}

class _SeenDemo extends AppDemo {
  const _SeenDemo();

  @override
  String get id => 'seen';

  @override
  DeviceKind get device => .phone;

  @override
  bool get isInteractive => false;

  @override
  String get note => 'Note';

  @override
  String get semanticLabel => 'A phone';

  @override
  Widget buildScreen({required bool hasBeenSeen}) =>
      Text(hasBeenSeen ? 'Seen' : 'Not yet');
}
