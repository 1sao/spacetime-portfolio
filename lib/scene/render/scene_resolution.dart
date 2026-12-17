import 'dart:ui';

import '../pixel_art/held_body_views.dart';
import '../pixel_art/pixel_grid.dart';

/// How finely the scene is drawn.
class SceneResolution {
  const SceneResolution({
    required this.pixelRatio,
    required this.skyFocalLength,
    required this.scale,
    required this.heldBodyViews,
    required this.twinklesPerSecond,
    this.enlargement,
  });

  /// The pixels that the scene draws for each logical pixel when [scale] is 1.
  final double pixelRatio;

  /// The focal length that the stars are placed for. It stays the same
  /// between framings.
  final double skyFocalLength;

  final HeldBodyViews heldBodyViews;

  final double twinklesPerSecond;

  /// How each layer grows to the screen on its own. Null if the scene is one
  /// picture.
  final LayerEnlargement? enlargement;

  /// How large the scene is drawn, compared with the screen, on each axis:
  /// 1 is full size, 0.5 is half the width and half the height.
  final double scale;

  /// For a frame that a crossfade shows at [opacity]. Keeps the frame's layers
  /// on the screen's grid of art pixels until most of the frame shows. Without
  /// this, the crossfade would cut their art pixels.
  SceneResolution inCrossfade(double opacity) => SceneResolution(
    pixelRatio: pixelRatio,
    skyFocalLength: skyFocalLength,
    scale: scale,
    heldBodyViews: heldBodyViews,
    twinklesPerSecond: twinklesPerSecond,
    enlargement: enlargement?.withGlide(
      ((opacity - _maxOpacityOnGrid) / (1 - _maxOpacityOnGrid)).clamp(0.0, 1.0),
    ),
  );

  static const _maxOpacityOnGrid = 0.75;

  /// Maps [rect] from the screen's logical pixels to the drawn scene's.
  Rect toDrawn(Rect rect) => rect.topLeft * scale & rect.size * scale;
}
