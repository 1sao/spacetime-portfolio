import 'dart:ui';

import '../../space/system/body_look.dart';
import '../render/shader/blank_image.dart';
import '../render/shader/checked_uniforms.dart';
import 'held_body_views.dart';
import 'pixel_art.dart';
import 'pixel_art_table.dart';
import 'pixel_grid.dart';

/// A look's tables and effects, and how much of the look shows: 0 is none, 1 is
/// all of it.
typedef AppliedPixelArt = ({
  PixelArtTables tables,
  HeldBodyViews heldBodyViews,
  Set<PixelArtEffect> effects,
  double nebulaBrightness,
  double twinklesPerSecond,
  StarDrawing starDrawing,
  SkyProjection skyProjection,
  double strength,
});

/// The uniforms of `shaders/include/pixel_art.glsl`.
class PixelArtUniforms {
  PixelArtUniforms(FragmentShader shader)
    : _strength = shader.getSingleUniformFloat('uArtStrength'),
      _ditherSize = shader.getSingleUniformFloat('uDitherSize'),
      _ditherOrigin = shader.getUniformVec2('uDitherOrigin'),
      _glowSteps = shader.getSingleUniformFloat('uGlowSteps');

  static final _noTable = blankImage();

  static const _drawnGlowSteps = 5.0;

  /// More steps than the 256 of a pixel's channel, so they do not show.
  static const _smoothGlowSteps = 4096.0;

  final UniformFloatSlot _strength;
  final UniformFloatSlot _ditherSize;
  final UniformVec2Slot _ditherOrigin;
  final UniformFloatSlot _glowSteps;

  /// Returns the image for the sampler: the colors of [body], or of the hole
  /// and the sky. Null keeps the scene's own colors.
  ///
  /// The dither stays in place on the layer's center, which is at [place].
  Image set(
    AppliedPixelArt? applied, {
    required GridPlace? place,
    BodyLook? body,
  }) {
    final table = body == null
        ? applied?.tables.scene
        : applied?.tables.ofBody(body);
    _strength.set(applied?.strength ?? 0);
    _ditherSize.set((table?.ditherSize ?? 1).toDouble());
    // Every dither repeats after 8 art pixels.
    _ditherOrigin.set((place?.column ?? 0) % 8.0, (place?.row ?? 0) % 8.0);
    _glowSteps.set(
      applied != null && applied.effects.contains(PixelArtEffect.glow)
          ? _drawnGlowSteps
          : _smoothGlowSteps,
    );
    return table?.image ?? _noTable;
  }
}
