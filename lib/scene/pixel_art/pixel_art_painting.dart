import 'dart:ui';

import '../../space/frame_snapshot.dart';
import '../render/rects_outside.dart';
import '../render/scene_renderer.dart';
import '../render/scene_resolution.dart';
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
    required double skyFocalLength,
    required List<Rect> hiddenRects,
  }) {
    final resolution = SceneResolution(
      skyFocalLength: skyFocalLength,
      grid: ArtPixelGrid(
        devicePixelsPerArtPixel: (artPixelSize * pixelRatio).round().clamp(
          1,
          1000,
        ),
        pixelRatio: pixelRatio,
      ),
    );
    // One more on each side, for a layer between two art pixels.
    final artPixels = (Offset.zero & size * resolution.scale).inflate(1);
    final parts =
        Rect.fromLTRB(
          artPixels.left.floorToDouble(),
          artPixels.top.floorToDouble(),
          artPixels.right.ceilToDouble(),
          artPixels.bottom.ceilToDouble(),
        ).rectsOutside([
          for (final rect in hiddenRects) resolution.toDrawn(rect).deflate(1),
        ]);
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    paint(canvas, frame, resolution, parts: parts);
    canvas.restore();
  }
}
