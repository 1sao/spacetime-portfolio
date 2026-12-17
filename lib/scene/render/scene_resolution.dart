import 'dart:ui';

import '../pixel_art/art_pixel_grid.dart';

/// How finely the scene is drawn.
class SceneResolution {
  const SceneResolution({required this.skyFocalLength, required this.grid});

  /// The focal length that the stars are placed for. It stays the same
  /// between framings.
  final double skyFocalLength;

  final ArtPixelGrid grid;

  double get scale => grid.scale;

  /// For a frame that a crossfade shows at [opacity]. Keeps the frame's layers
  /// on the screen's grid of art pixels until most of the frame shows. Without
  /// this, the crossfade would cut their art pixels.
  SceneResolution inCrossfade(double opacity) => SceneResolution(
    skyFocalLength: skyFocalLength,
    grid: grid.withOffGridShare(
      ((opacity - _maxOpacityOnGrid) / (1 - _maxOpacityOnGrid)).clamp(0.0, 1.0),
    ),
  );

  static const _maxOpacityOnGrid = 0.75;

  /// Maps [rect] from the screen's logical pixels to the drawn scene's.
  Rect toDrawn(Rect rect) => rect.topLeft * scale & rect.size * scale;
}
