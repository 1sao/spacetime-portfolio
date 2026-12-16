import 'dart:ui';

import '../../../space/system/system.dart';
import '../../pixel_art/small_texture.dart';
import '../looks.dart';
import '../shader/baked_image.dart';
import '../shader/checked_uniforms.dart';
import 'lensing_radius.dart';

const holeTexturesAsset = 'shaders/hole_textures.frag';

/// The textures that the scene shader reads for the hole, baked by
/// `shaders/hole_textures.frag`.
class HoleTextures {
  HoleTextures._(this.diskPattern, this.path);

  /// Bakes the textures with [program] for [look].
  ///
  /// A plain disk has so few texels that only its largest shapes are left.
  factory HoleTextures.bake(
    FragmentProgram program,
    HoleLook look, {
    int? plainTexels,
    double patternCells = 10,
  }) {
    Image bake(int width, int height, int kind) {
      final shader = program.fragmentShader();
      shader
          .getUniformVec2('uResolution')
          .set(width.toDouble(), height.toDouble());
      shader.getSingleUniformFloat('uKind').set(kind.toDouble());
      shader.getSingleUniformFloat('uLensingRadius').set(lensingRadius);
      shader.getSingleUniformFloat('uDiskOuter').set(holeDiskOuterRadius);
      shader.getSingleUniformFloat('uPull').set(look.pull);
      shader.getSingleUniformFloat('uPatternCells').set(patternCells);
      return shader.bakeAndDispose(width, height);
    }

    // The path table is pathColumns by pathRows texels
    // (shaders/include/hole.glsl).
    final diskPattern = bake(1024, 1024, 0);
    return HoleTextures._(
      plainTexels != null
          ? diskPattern.shrinkAndDispose(
              plainTexels,
              plainTexels,
              hasColumnBorder: false,
              hasRowBorder: false,
            )
          : diskPattern,
      bake(512, 34, 1),
    );
  }

  /// The disk's pattern, which the disk turns with.
  final Image diskPattern;

  /// For each distance at which a straight ray would pass the hole: where
  /// the ray goes inside the sphere in which the hole bends light, how far
  /// it turns there, and the glow it gathers (see `shaders/include/hole.glsl`).
  final Image path;

  /// In the order in which `shaders/include/hole_light.glsl` declares their
  /// samplers.
  List<Image> get images => [diskPattern, path];

  void dispose() {
    diskPattern.dispose();
    path.dispose();
  }
}
