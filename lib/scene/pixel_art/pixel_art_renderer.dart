import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/widgets.dart' show Matrix4;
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

/// Draws each layer of the scene small, in the colors of a [PixelArt] look,
/// and grows it to the screen with each art pixel as a square of one color.
class PixelArtRenderer {
  /// How often the stars change, with [PixelArtEffect.twinkling].
  static const _twinklesPerSecond = 6.0;

  /// How often the stars change while the scene holds still for reading.
  static const _readingTwinklesPerSecond = 1.5;

  final _heldBodyViews = HeldBodyViews();

  void paint(
    Canvas canvas,
    Size size,
    FrameSnapshot frame,
    PixelArt pixelArt,
    PixelArtTables? tables,
    SceneRenderer sceneRenderer, {
    required double pixelRatio,
    required double skyFocalLength,
    required List<Rect> hiddenRects,
    required bool isHeldForReading,
  }) {
    // Whole device pixels, or the art pixels differ in size.
    final basePixelSize =
        (pixelArt.pixelSize * pixelRatio).round().clamp(1, 1000) / pixelRatio;
    // Where the scene would turn soft, the pixels grow.
    final growth = pixelArt.hasDissolve
        ? 1
        : math.min((1 / frame.softness.scale).round(), 4);
    final pixelSize = basePixelSize * growth;
    // With all colors, the table would only make them coarser.
    final applied = tables == null || pixelArt.colors is AllColors
        ? null
        : (
            tables: tables,
            heldBodyViews: _heldBodyViews,
            effects: pixelArt.effects,
            nebulaBrightness: pixelArt.nebulaBrightness,
            twinklesPerSecond: isHeldForReading
                ? _readingTwinklesPerSecond
                : _twinklesPerSecond,
          );
    final resolution = SceneResolution(
      pixelRatio: 1,
      skyFocalLength: skyFocalLength,
      skyPixelRatio: 1 / basePixelSize,
      scale: 1 / pixelSize,
      border: 0,
      pixelArt: applied,
      enlargement: pixelArt.effects.contains(PixelArtEffect.gliding)
          ? LayerEnlargement(
              pixelRatio: pixelRatio,
              factor: pixelSize * pixelRatio,
            )
          : null,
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
    if (resolution.enlargement != null) {
      sceneRenderer.paint(canvas, frame, resolution, parts: parts);
      canvas.restore();
      return;
    }
    final enlargement = pixelRatio / resolution.scale;
    canvas
      ..saveLayer(
        null,
        Paint()
          ..imageFilter = ImageFilter.matrix(
            Matrix4.diagonal3Values(enlargement, enlargement, 1).storage,
            filterQuality: FilterQuality.none,
          ),
      )
      // One device pixel of the layer is one art pixel.
      ..scale(1 / pixelRatio);
    sceneRenderer.paint(canvas, frame, resolution, parts: parts);
    canvas
      ..restore()
      ..restore();
  }
}
