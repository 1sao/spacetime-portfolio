import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/pixel_art/pixel_text.dart';

import '../../matchers.dart';

void main() {
  test('a square of the letters is whole device pixels, about 2 logical '
      'pixels', () {
    for (final ratio in [0.5, 1.0, 1.25, 1.5, 1.75, 2.0, 3.0]) {
      final devicePixels = PixelText.squareSizeOf(ratio) * ratio;
      expect(devicePixels, nearlyEquals(devicePixels.roundToDouble()));
      expect(devicePixels, greaterThanOrEqualTo(1), reason: 'at $ratio');
      expect(
        PixelText.squareSizeOf(ratio),
        closeTo(2, 0.5 / ratio + 1e-9),
        reason: 'at $ratio',
      );
    }
  });

  testWidgets('the letters are as wide as their squares at the device '
      'pixel ratio', (tester) async {
    tester.view.devicePixelRatio = 1.25;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const Center(
        child: PixelText('AB', color: Color(0xFFFFFFFF), height: 20),
      ),
    );
    // Two letters of 5 squares, and a square between them. At 1.25, a square
    // is 3 device pixels.
    expect(tester.getSize(find.byType(PixelText)).width, 11 * 3 / 1.25);
  });
}
