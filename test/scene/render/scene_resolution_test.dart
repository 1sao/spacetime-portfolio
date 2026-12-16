import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/pixel_art/held_body_views.dart';
import 'package:spacetime_portfolio/scene/render/scene_resolution.dart';

import '../../blank_scene.dart';

void main() {
  const rect = Rect.fromLTWH(40, 400, 800, 1200);

  test('toDrawn is the rectangle itself at full size', () {
    expect(fullSizeResolution(skyFocalLength: 1).toDrawn(rect), rect);
  });

  test('toDrawn on a small scene is the rectangle scaled', () {
    final resolution = SceneResolution(
      pixelRatio: 2,
      skyFocalLength: 1,
      scale: 0.5,
      pixelArt: (heldBodyViews: HeldBodyViews(), twinklesPerSecond: 0),
    );
    expect(resolution.toDrawn(rect), const Rect.fromLTWH(20, 200, 400, 600));
  });
}
