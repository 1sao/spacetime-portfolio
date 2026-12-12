import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/ui/reading/app_demo/wheel_latch.dart';

void main() {
  testWidgets('a wheel transaction that starts on the page stays on the page '
      'until it ends', (tester) async {
    final page = ScrollController();
    final app = ScrollController();
    addTearDown(page.dispose);
    addTearDown(app.dispose);
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The app's list is 100 to 300 pixels below the page's top. The
    // pointer stays 50 pixels below the window's top.
    await tester.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: SingleChildScrollView(
          controller: page,
          child: Column(
            children: [
              const SizedBox(height: 100),
              WheelLatch(
                child: SizedBox(
                  height: 200,
                  child: ListView(
                    controller: app,
                    children: const [SizedBox(height: 1000)],
                  ),
                ),
              ),
              const SizedBox(height: 1600),
            ],
          ),
        ),
      ),
    );

    // The first event is over the page, the next over the app's list.
    await _scroll(tester, timeStamp: .zero);
    await _scroll(tester, timeStamp: const Duration(milliseconds: 16));
    expect(page.offset, 200);
    expect(app.offset, 0);

    await tester.pump(WheelLatch.transactionTimeout);
    await _scroll(tester, timeStamp: const Duration(seconds: 1));
    expect(page.offset, 200);
    expect(app.offset, 100);
  });
}

/// Scrolls 100 pixels down with the pointer 50 pixels below the window's
/// top, and pumps one frame.
Future<void> _scroll(WidgetTester tester, {required Duration timeStamp}) async {
  tester.binding.handlePointerEvent(
    PointerScrollEvent(
      timeStamp: timeStamp,
      position: const Offset(200, 50),
      scrollDelta: const Offset(0, 100),
      kind: .trackpad,
    ),
  );
  await tester.pump();
}
