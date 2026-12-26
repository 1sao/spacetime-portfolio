import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/demos/device_kind.dart';
import 'package:spacetime_portfolio/demos/speech/speak_screen.dart';
import 'package:spacetime_portfolio/demos/speech/speech_content.dart';

void main() {
  testWidgets('the animation waits until the visitor has seen the phone, then '
      'plays to its end', (tester) async {
    await _pumpSpeakScreen(tester, hasBeenSeen: false);
    await tester.pumpAndSettle();
    expect(_listeningButton, findsOne);

    await _pumpSpeakScreen(tester, hasBeenSeen: true);
    await tester.pumpAndSettle();
    expect(_listeningButton, findsNothing);
    expect(find.text(SpeechContent.saidAloud), findsOne);
  });

  testWidgets('a tap on the button plays the animation again from the start', (
    tester,
  ) async {
    await _pumpSpeakScreen(tester, hasBeenSeen: true);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(_listeningButton, findsOne);

    await tester.pumpAndSettle();
    expect(_listeningButton, findsNothing);
  });

  testWidgets('with reduced motion, the phrase is said from the start, and a '
      'tap changes nothing', (tester) async {
    await _pumpSpeakScreen(tester, hasBeenSeen: false, isMotionReduced: true);
    expect(_listeningButton, findsNothing);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(_listeningButton, findsNothing);
  });
}

final _listeningButton = find.widgetWithText(
  FilledButton,
  SpeechContent.listening,
);

Future<void> _pumpSpeakScreen(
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
          child: SpeakScreen(hasBeenSeen: hasBeenSeen),
        ),
      ),
    ),
  );
}
