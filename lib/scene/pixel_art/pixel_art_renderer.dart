import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/frame_snapshot.dart';
import '../render/rects_outside.dart';
import '../render/scene_renderer.dart';
import '../render/scene_resolution.dart';
import 'held_body_views.dart';
import 'pixel_art.dart';
import 'pixel_art_table.dart';
import 'pixel_grid.dart';

final pixelArtRendererProvider = Provider<PixelArtRenderer>(
  (ref) => PixelArtRenderer(),
);

/// Draws each layer of the scene small, in its art colors, and grows it to
/// the screen with each art pixel as a square of one color.
class PixelArtRenderer {
  /// How often the stars change.
  static const _twinklesPerSecond = 6.0;

  /// How often the stars change while the scene holds still for reading.
  static const _readingTwinklesPerSecond = 1.5;

  final _heldBodyViews = HeldBodyViews();

  void paint(
    Canvas canvas,
    Size size,
    FrameSnapshot frame,
    PixelArtTables? tables,
    SceneRenderer sceneRenderer, {
    required double pixelRatio,
    required double skyFocalLength,
    required List<Rect> hiddenRects,
    required bool isHeldForReading,
  }) {
    // Whole device pixels, or the art pixels differ in size.
    final pixelSize =
        (artPixelSize * pixelRatio).round().clamp(1, 1000) / pixelRatio;
    final resolution = SceneResolution(
      pixelRatio: 1,
      skyFocalLength: skyFocalLength,
      skyPixelRatio: 1 / pixelSize,
      scale: 1 / pixelSize,
      border: 0,
      pixelArt: tables == null
          ? null
          : (
              tables: tables,
              heldBodyViews: _heldBodyViews,
              twinklesPerSecond: isHeldForReading
                  ? _readingTwinklesPerSecond
                  : _twinklesPerSecond,
            ),
      enlargement: LayerEnlargement(
        pixelRatio: pixelRatio,
        factor: pixelSize * pixelRatio,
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
    sceneRenderer.paint(canvas, frame, resolution, parts: parts);
    canvas.restore();
  }
}
