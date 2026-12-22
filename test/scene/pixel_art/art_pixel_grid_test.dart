import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/pixel_art/art_pixel_grid.dart';

import '../../blank_scene.dart';

void main() {
  const rect = Rect.fromLTWH(40, 400, 800, 1200);

  test('toArtPixels is the rectangle itself at full size', () {
    expect(fullSizeGrid.toArtPixels(rect), rect);
  });

  test('toArtPixels on a small scene is the rectangle scaled', () {
    const grid = ArtPixelGrid(devicePixelsPerArtPixel: 4, pixelRatio: 2);
    expect(grid.toArtPixels(rect), const Rect.fromLTWH(20, 200, 400, 600));
  });
}
