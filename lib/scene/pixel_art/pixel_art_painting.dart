import 'dart:ui';

import '../../space/frame_snapshot.dart';
import '../render/rects_outside.dart';
import '../render/scene_renderer.dart';
import 'art_pixel_grid.dart';
import 'pixel_art.dart';

extension PixelArtPainting on SceneRenderer {
  /// Draws each layer of the scene small, in its art colors, and grows it to
  /// the screen with each art pixel as a square of one color.
  void paintPixelArt(
    Canvas canvas,
    Size size,
    FrameSnapshot frame, {
    required double pixelRatio,
    required List<Rect> hiddenRects,
  }) {
    final grid = ArtPixelGrid(
      devicePixelsPerArtPixel: (artPixelSize * pixelRatio).round().clamp(
        1,
        1000,
      ),
      pixelRatio: pixelRatio,
    );
    // One more on each side, for a layer between two art pixels.
    final artPixels = (Offset.zero & size * grid.scale).inflate(1);
    final parts =
        Rect.fromLTRB(
          artPixels.left.floorToDouble(),
          artPixels.top.floorToDouble(),
          artPixels.right.ceilToDouble(),
          artPixels.bottom.ceilToDouble(),
        ).rectsOutside([
          // Draw one art pixel under each surface's edges, so that no gap shows
          // there.
          for (final rect in hiddenRects) grid.toArtPixels(rect).deflate(1),
        ]);
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    paint(canvas, frame, grid, parts: parts);
    canvas.restore();
  }
}
