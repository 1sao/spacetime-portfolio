import 'dart:math' as math;
import 'dart:ui';

import '../../../space/system/system.dart';
import '../looks.dart';
import '../shader/checked_uniforms.dart';
import '../shader/uniform_values.dart';
import 'lensing_radius.dart';

/// The uniforms of the hole's files in `shaders/include/`.
class HoleUniforms {
  HoleUniforms(FragmentShader shader, HoleLook look)
    : _diskAngle = shader.getSingleUniformFloat('uDiskAngle') {
    shader.getSingleUniformFloat('uHoleShadowRadius').set(holeShadowRadius);
    shader.getSingleUniformFloat('uLensingRadius').set(lensingRadius);
    shader.getSingleUniformFloat('uDiskOuter').set(holeDiskOuterRadius);
    shader.getSingleUniformFloat('uPull').set(look.pull);
    shader.getUniformVec3('uDiskInnerColor').setRgb(look.diskInnerColor);
    shader.getUniformVec3('uDiskOuterColor').setRgb(look.diskOuterColor);
    shader.getSingleUniformFloat('uDiskBrightness').set(look.diskBrightness);
    shader.getUniformVec3('uJetColor').setRgb(look.jetColor);
    shader.getSingleUniformFloat('uJetBrightness').set(look.jetBrightness);
    shader.getSingleUniformFloat('uJetLength').set(look.jetLength);
    shader.getUniformVec3('uGlowColor').setRgb(look.glowColor);
    shader.getUniformVec3('uTint').setRgb(look.tint);
    shader.getUniformVec3('uContrast').setRgb(look.contrast);
  }

  final UniformFloatSlot _diskAngle;

  void set({required double spinTime}) {
    // Wrapped to a turn, so that a 32-bit float keeps its precision.
    _diskAngle.set((holeDiskSpinRate * spinTime) % (2 * math.pi));
  }
}
