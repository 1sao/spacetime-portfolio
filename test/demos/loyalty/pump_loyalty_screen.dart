import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/demos/loyalty/loyalty_screen.dart';

/// Pumps the loyalty app on a small phone's screen, which its list does not
/// fit.
Future<void> pumpLoyaltyScreen(
  WidgetTester tester, {
  required bool hasBeenSeen,
  bool isMotionReduced = false,
}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: isMotionReduced),
            child: LoyaltyScreen(hasBeenSeen: hasBeenSeen),
          ),
        ),
      ),
    ),
  );
}
