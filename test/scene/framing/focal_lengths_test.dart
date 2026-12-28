import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/framing/focal_lengths.dart';
import 'package:spacetime_portfolio/space/camera/camera.dart';

import 'screens.dart';

void main() {
  const smallSidewaysPhones = [
    Screen(width: 568, height: 320),
    Screen(width: 667, height: 375),
    Screen(width: 740, height: 360),
  ];

  for (final screen in [...screens, ...smallSidewaysPhones]) {
    test('the large stars fit in their cells at ${screen.name}', () {
      final focalLengths = FocalLengths.of(screen);
      expect(
        focalLengths.stations / focalLengths.sky,
        greaterThan(_minShareOfSky),
      );
    });
  }
}

/// The stations' focal length must be more than this share of the sky's.
/// Otherwise the large stars reach past their cells, and are cut.
const _minShareOfSky = 0.65;
