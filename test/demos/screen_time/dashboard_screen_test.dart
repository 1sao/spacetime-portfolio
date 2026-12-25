import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/demos/device_kind.dart';
import 'package:spacetime_portfolio/demos/screen_time/dashboard_screen.dart';
import 'package:spacetime_portfolio/demos/screen_time/screen_time_content.dart';
import 'package:spacetime_portfolio/demos/screen_time/screen_time_ring.dart';

void main() {
  testWidgets('the ring is empty until the visitor has seen the phone, then '
      'it fills', (tester) async {
    await _pumpDashboardScreen(tester, hasBeenSeen: false);
    await tester.pumpAndSettle();
    expect(tester.ring.fill, 0);

    await _pumpDashboardScreen(tester, hasBeenSeen: true);
    await tester.pumpAndSettle();
    expect(tester.ring.fill, 1);
  });

  testWidgets('with reduced motion, the ring is full at once', (tester) async {
    await _pumpDashboardScreen(
      tester,
      hasBeenSeen: false,
      isMotionReduced: true,
    );

    expect(tester.ring.fill, 1);
  });

  testWidgets('the time limit grows by the minutes that the parent gives, '
      'until the parent takes them back', (tester) async {
    await _pumpDashboardScreen(tester, hasBeenSeen: true);
    await tester.pumpAndSettle();

    await tester.tap(find.text(ScreenTimeContent.grantRequest));
    await tester.pumpAndSettle();
    expect(
      tester.ring.limitInMinutes,
      ScreenTimeContent.dailyLimitInMinutes +
          ScreenTimeContent.requestedMinutes,
    );

    await tester.tap(find.text(ScreenTimeContent.undo));
    await tester.pumpAndSettle();
    expect(tester.ring.limitInMinutes, ScreenTimeContent.dailyLimitInMinutes);
  });

  testWidgets('when the parent declines the request, the time limit stays '
      'the same', (tester) async {
    await _pumpDashboardScreen(tester, hasBeenSeen: true);
    await tester.pumpAndSettle();

    await tester.tap(find.text(ScreenTimeContent.declineRequest));
    await tester.pumpAndSettle();

    expect(tester.ring.limitInMinutes, ScreenTimeContent.dailyLimitInMinutes);
  });
}

Future<void> _pumpDashboardScreen(
  WidgetTester tester, {
  required bool hasBeenSeen,
  bool isMotionReduced = false,
}) async {
  tester.view.physicalSize = DeviceKind.phone.screenSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: isMotionReduced),
          child: DashboardScreen(hasBeenSeen: hasBeenSeen),
        ),
      ),
    ),
  );
}

extension on WidgetTester {
  ScreenTimeRing get ring => widget(find.byType(ScreenTimeRing));
}
