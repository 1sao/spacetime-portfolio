import 'dart:ui';

import '../pixel_art/pixel_art.dart';
import '../pixel_art/pixel_art_uniforms.dart';
import '../pixel_art/pixel_grid.dart';

/// How finely the scene is drawn.
class SceneResolution {
  const SceneResolution({
    required this.pixelRatio,
    required this.skyFocalLength,
    required this.scale,
    required this.border,
    double? skyPixelRatio,
    this.pixelArt,
    this.enlargement,
  }) : skyPixelRatio = skyPixelRatio ?? pixelRatio;

  const SceneResolution.sharp({
    required this.pixelRatio,
    required this.skyFocalLength,
  }) : scale = 1,
       border = 0,
       pixelArt = null,
       enlargement = null,
       skyPixelRatio = pixelRatio;

  /// The screen's device pixels for each logical pixel.
  final double pixelRatio;

  /// The sky's lattice is made for it (see `FocalLengths.sky`).
  final double skyFocalLength;

  /// The look that the scene's own shaders give it. Null for none.
  final AppliedPixelArt? pixelArt;

  /// How each layer grows to the screen on its own. Null if the scene is one
  /// picture.
  final LayerEnlargement? enlargement;

  bool hasEffect(PixelArtEffect effect) =>
      pixelArt?.effects.contains(effect) ?? false;

  /// The [pixelRatio] that the sky's lattice is made for. Pixel art needs a
  /// coarser lattice, so that each star fills at least one art pixel.
  final double skyPixelRatio;

  /// How large the scene is drawn, compared with the screen, on each axis:
  /// 1 is full size, 0.5 is half the width and half the height.
  final double scale;

  /// The drawn scene's logical pixels outside the screen, on each side.
  final double border;

  /// For a frame that a dissolve shows at [opacity]. Keeps the frame's layers
  /// on the screen's grid of art pixels until most of the frame shows. Without
  /// this, the dissolve would cut their art pixels.
  SceneResolution inDissolve(double opacity) => SceneResolution(
    pixelRatio: pixelRatio,
    skyFocalLength: skyFocalLength,
    skyPixelRatio: skyPixelRatio,
    scale: scale,
    border: border,
    pixelArt: pixelArt,
    enlargement: enlargement?.withGlide(
      ((opacity - _maxOpacityOnGrid) / (1 - _maxOpacityOnGrid)).clamp(0.0, 1.0),
    ),
  );

  static const _maxOpacityOnGrid = 0.75;

  /// Maps [rect] from the screen's logical pixels to the drawn scene's.
  Rect toDrawn(Rect rect) =>
      (rect.topLeft * scale & rect.size * scale).shift(Offset(border, border));
}
