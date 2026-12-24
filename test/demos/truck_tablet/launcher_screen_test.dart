import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/demos/device_kind.dart';
import 'package:spacetime_portfolio/demos/truck_tablet/app_tile.dart';
import 'package:spacetime_portfolio/demos/truck_tablet/launcher_content.dart';
import 'package:spacetime_portfolio/demos/truck_tablet/launcher_screen.dart';

void main() {
  testWidgets('the restored apps are dark until the visitor has seen the '
      'tablet, then they get their colors', (tester) async {
    await _pumpLauncher(tester, hasBeenSeen: false);
    await tester.pumpAndSettle();
    expect(tester.darkApps, LauncherContent.restoredApps);

    await _pumpLauncher(tester, hasBeenSeen: true);
    await tester.pumpAndSettle();
    expect(tester.darkApps, isEmpty);
  });

  testWidgets('with reduced motion, all apps have their colors at once', (
    tester,
  ) async {
    await _pumpLauncher(tester, hasBeenSeen: false, isMotionReduced: true);

    expect(tester.darkApps, isEmpty);
  });
}

Future<void> _pumpLauncher(
  WidgetTester tester, {
  required bool hasBeenSeen,
  bool isMotionReduced = false,
}) async {
  tester.view.physicalSize = DeviceKind.tablet.screenSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: isMotionReduced),
          child: LauncherScreen(hasBeenSeen: hasBeenSeen),
        ),
      ),
    ),
  );
}

extension on WidgetTester {
  List<LauncherApp> get darkApps => [
    for (final tile in widgetList<AppTile>(find.byType(AppTile)))
      if (tile.fill < 1) tile.app,
  ];
}
