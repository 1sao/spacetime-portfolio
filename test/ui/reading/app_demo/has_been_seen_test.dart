import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/ui/reading/app_demo/has_been_seen.dart';

void main() {
  testWidgets('a widget is seen when nine tenths of it stay in view long '
      'enough', (tester) async {
    final page = await _pumpPage(tester, viewHeight: 600);

    page.jumpTo(_boxTop + 0.9 * _boxHeight - 600 - 1);
    await tester.pump(_longTime);
    expect(find.text('Seen'), findsNothing);

    page.jumpTo(_boxTop + 0.9 * _boxHeight - 600);
    await tester.pump(_longTime);
    expect(find.text('Seen'), findsOneWidget);
  });

  testWidgets('a widget that a fast scroll passes is not seen', (tester) async {
    final page = await _pumpPage(tester, viewHeight: 600);

    page.jumpTo(_boxTop);
    await tester.pump(const Duration(milliseconds: 100));
    page.jumpTo(_boxTop + 1000);
    await tester.pump(_longTime);

    expect(find.text('Seen'), findsNothing);
  });

  testWidgets('a widget stays seen after it leaves the view', (tester) async {
    final page = await _pumpPage(tester, viewHeight: 600);

    page.jumpTo(_boxTop);
    await tester.pump(_longTime);
    page.jumpTo(0);
    await tester.pump(_longTime);

    expect(find.text('Seen', skipOffstage: false), findsOneWidget);
  });

  testWidgets('a widget taller than the view is seen when it almost fills the '
      'view', (tester) async {
    final page = await _pumpPage(tester, viewHeight: 300);

    page.jumpTo(_boxTop - 0.1 * _boxHeight - 1);
    await tester.pump(_longTime);
    expect(find.text('Seen'), findsNothing);

    page.jumpTo(_boxTop - 0.1 * _boxHeight);
    await tester.pump(_longTime);
    expect(find.text('Seen'), findsOneWidget);
  });

  testWidgets('a widget is seen without a scroll when the window grows', (
    tester,
  ) async {
    final page = await _pumpPage(tester, viewHeight: 600);
    page.jumpTo(_boxTop - 200);
    await tester.pump(_longTime);
    expect(find.text('Seen'), findsNothing);

    tester.view.physicalSize = const Size(800, 900);
    await tester.pump();
    await tester.pump(_longTime);

    expect(find.text('Seen'), findsOneWidget);
  });
}

const _boxTop = 2000.0;
const _boxHeight = 500.0;
const _longTime = Duration(seconds: 1);

/// Pumps a page with a box that shows "Seen" when it has been seen.
Future<ScrollController> _pumpPage(
  WidgetTester tester, {
  required double viewHeight,
}) async {
  final page = ScrollController();
  addTearDown(page.dispose);
  tester.view.physicalSize = Size(800, viewHeight);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery.fromView(
      view: tester.view,
      child: Directionality(
        textDirection: .ltr,
        child: SingleChildScrollView(
          controller: page,
          child: const Padding(
            padding: .symmetric(vertical: _boxTop),
            child: _Box(),
          ),
        ),
      ),
    ),
  );
  return page;
}

class _Box extends HookWidget {
  const _Box();

  @override
  Widget build(BuildContext context) {
    final key = useMemoized(GlobalKey.new);
    final hasBeenSeen = useHasBeenSeen(key);
    return SizedBox(
      key: key,
      height: _boxHeight,
      child: Text(hasBeenSeen ? 'Seen' : 'Not yet'),
    );
  }
}
