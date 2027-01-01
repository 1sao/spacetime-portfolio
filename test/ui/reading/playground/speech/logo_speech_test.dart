import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/ui/reading/playground/logo_pile.dart';
import 'package:spacetime_portfolio/ui/reading/playground/play_area.dart';
import 'package:spacetime_portfolio/ui/reading/playground/speech/logo_speech.dart';
import 'package:spacetime_portfolio/ui/reading/playground/tech_logos.dart';

void main() {
  testWidgets('when a logo is grabbed again just before the speech box closes, '
      'it stays open until one second after the release', (tester) async {
    final pile = LogoPile(logoHeight: 48)
      ..fit(
        const PlayArea(
          size: Size(856, 600),
          floorGapWidth: 36,
          textLines: [],
          obstacleParts: [],
          dropPoint: Offset(400, 100),
        ),
      )
      ..skipToRest();
    final speech = LogoSpeech(pile);
    void grab() => pile.grab(.git, pile.poseOf(.git)!.center);
    void release() => pile
      ..release(.git)
      ..advance(1 / 60);

    grab();
    speech.finish(.git);
    release();
    await tester.pump(const Duration(milliseconds: 999));
    grab();
    // Without the grab, the speech box would close in this time.
    await tester.pump(const Duration(milliseconds: 2));
    expect(speech.topic, TechLogo.git);

    release();
    await tester.pump(const Duration(milliseconds: 1001));
    expect(speech.topic, isNull);
    speech.dispose();
    pile.dispose();
  });
}
