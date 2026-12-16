import 'dart:ui';

import '../render/shader/checked_uniforms.dart';
import 'held_body_views.dart';
import 'pixel_art_table.dart';

/// What the layers keep from frame to frame for the pixel art.
typedef AppliedPixelArt = ({
  HeldBodyViews heldBodyViews,
  double twinklesPerSecond,
});

/// The uniforms of `shaders/include/pixel_art.glsl`, with the art colors of
/// one layer.
class PixelArtUniforms {
  PixelArtUniforms(FragmentShader shader, this._table)
    : _strength = shader.getSingleUniformFloat('uArtStrength');

  final PixelArtTable _table;
  final UniformFloatSlot _strength;

  /// Returns the image for the sampler. Null [applied] keeps the scene's own
  /// colors.
  Image set(AppliedPixelArt? applied) {
    _strength.set(applied == null ? 0 : 1);
    return _table.image;
  }
}
