import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/render/scene_resolution.dart';

void main() {
  const rect = Rect.fromLTWH(40, 400, 800, 1200);

  test('toDrawn is the rectangle itself on a sharp scene', () {
    const resolution = SceneResolution.sharp(pixelRatio: 2, skyFocalLength: 1);
    expect(resolution.toDrawn(rect), rect);
  });

  test('toDrawn on a soft scene is the rectangle scaled, and moved by the '
      'border', () {
    const resolution = SceneResolution(
      pixelRatio: 2,
      skyFocalLength: 1,
      scale: 0.5,
      border: 4,
    );
    expect(resolution.toDrawn(rect), const Rect.fromLTWH(24, 204, 400, 600));
  });
}
