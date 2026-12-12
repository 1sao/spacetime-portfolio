import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/demos/wheel_axis_lock.dart';

void main() {
  testWidgets('a wobble in a trackpad gesture over a row does not change the '
      'axis', (tester) async {
    final (page: _, :list, :row) = await _pumpRowInListInPage(tester);

    _scroll(tester, const [Offset(10, 30), Offset(10, 30), Offset(12, 8)]);

    expect((row.offset, list.offset), (0, 68));
  });

  testWidgets('when a trackpad gesture over a row turns from sideways to down, '
      'the list moves within four events', (tester) async {
    final (page: _, :list, :row) = await _pumpRowInListInPage(tester);

    _scroll(tester, List.filled(20, const Offset(20, 2)));
    expect((row.offset, list.offset), (400, 0));

    _scroll(
      tester,
      List.filled(4, const Offset(0, 20)),
      start: const Duration(milliseconds: 20 * 16),
    );
    expect(row.offset, 400);
    expect(list.offset, greaterThan(0));
  });

  testWidgets('a diagonal trackpad gesture over a row scrolls the page when '
      'the list is at its end', (tester) async {
    final (:page, :list, :row) = await _pumpRowInListInPage(tester);
    list.jumpTo(list.position.maxScrollExtent);
    await tester.pump();

    _scroll(tester, const [Offset(10, 30)]);

    expect((row.offset, page.offset), (0, 30));
  });
}

/// Pumps a page that starts with a list, which holds a row. The page and the
/// list scroll down, the row sideways.
Future<({ScrollController page, ScrollController list, ScrollController row})>
_pumpRowInListInPage(WidgetTester tester) async {
  final page = ScrollController();
  final list = ScrollController();
  final row = ScrollController();
  addTearDown(page.dispose);
  addTearDown(list.dispose);
  addTearDown(row.dispose);
  await tester.pumpWidget(
    Directionality(
      textDirection: .ltr,
      child: SingleChildScrollView(
        controller: page,
        child: Column(
          children: [
            SizedBox(
              height: 400,
              child: SingleChildScrollView(
                controller: list,
                child: SizedBox(
                  height: 1000,
                  child: SingleChildScrollView(
                    controller: row,
                    scrollDirection: .horizontal,
                    child: const WheelAxisLock(child: SizedBox(width: 3000)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    ),
  );
  return (page: page, list: list, row: row);
}

/// Scrolls by each of [scrollDeltas], 16 ms apart, with the pointer over the
/// row. [start] is the time of the first event.
void _scroll(
  WidgetTester tester,
  List<Offset> scrollDeltas, {
  Duration start = .zero,
}) {
  for (final (index, scrollDelta) in scrollDeltas.indexed) {
    tester.binding.handlePointerEvent(
      PointerScrollEvent(
        timeStamp: start + Duration(milliseconds: 16 * index),
        position: const Offset(200, 50),
        scrollDelta: scrollDelta,
        kind: .trackpad,
      ),
    );
  }
}
