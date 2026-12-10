import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/scene_softness.dart';

import '../matchers.dart';

void main() {
  test('on the way from sharp to soft, the scale goes down only where the '
      'blur is as strong in drawn pixels as when the scene is soft', () {
    const soft = SceneSoftness.soft;
    final way = [for (var percent = 1; percent <= 100; percent++) percent / 100]
        .map(soft.at)
        .toList();
    expect(soft.at(0), SceneSoftness.sharp);
    expect(way.last, soft);
    expect(way.first.scale, 1);
    for (final SceneSoftness(:scale, :blur) in way) {
      if (scale < 1) {
        expect(
          blur,
          atLeastNearly(soft.blur),
          reason: 'scale $scale, blur $blur',
        );
      }
    }
  });

  test('a sharp softness stays sharp all the way', () {
    expect(SceneSoftness.sharp.at(0.5), SceneSoftness.sharp);
  });
}
