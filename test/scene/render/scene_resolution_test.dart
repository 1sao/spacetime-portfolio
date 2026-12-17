import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/pixel_art/art_pixel_grid.dart';
import 'package:spacetime_portfolio/scene/render/scene_resolution.dart';

import '../../blank_scene.dart';

void main() {
  const rect = Rect.fromLTWH(40, 400, 800, 1200);

  test('toDrawn is the rectangle itself at full size', () {
    expect(fullSizeResolution(skyFocalLength: 1).toDrawn(rect), rect);
  });

  test('toDrawn on a small scene is the rectangle scaled', () {
    const resolution = SceneResolution(
      skyFocalLength: 1,
      grid: ArtPixelGrid(devicePixelsPerArtPixel: 4, pixelRatio: 2),
    );
    expect(resolution.toDrawn(rect), const Rect.fromLTWH(20, 200, 400, 600));
  });
}
