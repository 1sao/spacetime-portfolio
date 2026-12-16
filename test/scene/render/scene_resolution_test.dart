import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/render/scene_resolution.dart';

void main() {
  const rect = Rect.fromLTWH(40, 400, 800, 1200);

  test('toDrawn is the rectangle itself at full size', () {
    const resolution = SceneResolution.sharp(pixelRatio: 2, skyFocalLength: 1);
    expect(resolution.toDrawn(rect), rect);
  });

  test('toDrawn on a small scene is the rectangle scaled', () {
    const resolution = SceneResolution(
      pixelRatio: 2,
      skyFocalLength: 1,
      scale: 0.5,
    );
    expect(resolution.toDrawn(rect), const Rect.fromLTWH(20, 200, 400, 600));
  });
}
