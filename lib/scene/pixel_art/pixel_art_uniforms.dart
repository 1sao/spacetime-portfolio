import 'dart:ui';

import '../../space/system/body_look.dart';
import '../render/shader/blank_image.dart';
import '../render/shader/checked_uniforms.dart';
import 'held_body_views.dart';
import 'pixel_art_table.dart';

/// The art colors, and what the layers keep from frame to frame.
typedef AppliedPixelArt = ({
  PixelArtTables tables,
  HeldBodyViews heldBodyViews,
  double twinklesPerSecond,
});

/// The uniforms of `shaders/include/pixel_art.glsl`.
class PixelArtUniforms {
  PixelArtUniforms(FragmentShader shader)
    : _strength = shader.getSingleUniformFloat('uArtStrength'),
      _glowStepsSlot = shader.getSingleUniformFloat('uGlowSteps');

  static final _noTable = blankImage();

  static const _glowSteps = 5.0;

  final UniformFloatSlot _strength;
  final UniformFloatSlot _glowStepsSlot;

  /// Returns the image for the sampler: the colors of [body], or of the hole
  /// and the sky. Null keeps the scene's own colors.
  Image set(AppliedPixelArt? applied, {BodyLook? body}) {
    final table = body == null
        ? applied?.tables.scene
        : applied?.tables.ofBody(body);
    _strength.set(table == null ? 0 : 1);
    _glowStepsSlot.set(_glowSteps);
    return table?.image ?? _noTable;
  }
}
