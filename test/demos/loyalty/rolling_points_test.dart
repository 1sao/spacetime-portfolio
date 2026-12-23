import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'pump_loyalty_screen.dart';

void main() {
  testWidgets("the points do not roll again after the app's list scrolls them "
      'away', (tester) async {
    await pumpLoyaltyScreen(tester, hasBeenSeen: true);
    await tester.pumpAndSettle();
    expect(find.text('0'), findsNothing);

    final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
    list.position.jumpTo(list.position.maxScrollExtent);
    await tester.pump();
    list.position.jumpTo(0);
    await tester.pump();

    expect(find.text('0'), findsNothing);
  });

  testWidgets('with reduced motion, the points show at once', (tester) async {
    await pumpLoyaltyScreen(tester, hasBeenSeen: false, isMotionReduced: true);

    expect(find.text('1337'), findsOneWidget);
  });
}
