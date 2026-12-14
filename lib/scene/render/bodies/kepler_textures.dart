import 'dart:ui';

import '../../pixel_art/small_texture.dart';
import '../shader/baked_image.dart';
import '../shader/blank_image.dart';
import '../shader/checked_uniforms.dart';
import 'planet_textures.dart';

const keplerTexturesAsset = 'shaders/kepler_textures.frag';

/// The three textures that `shaders/include/planet_kepler.glsl` reads, each
/// with a border of one texel on each side.
class KeplerTextures implements PlanetTextures {
  KeplerTextures._(this.surface, this.noise, this.detail);

  /// Draws the textures with [program], `shaders/kepler_textures.frag`.
  ///
  /// Plain ones have so few texels that only the larger shapes are left.
  factory KeplerTextures.bake(FragmentProgram program, {bool isPlain = false}) {
    Image bake(int texels, int kind) {
      final size = texels + 2;
      final shader = program.fragmentShader();
      shader
          .getUniformVec2('uResolution')
          .set(size.toDouble(), size.toDouble());
      shader.getSingleUniformFloat('uKind').set(kind.toDouble());
      return shader.bakeAndDispose(size, size);
    }

    return isPlain
        ? KeplerTextures._(
            bake(1024, 0).shrinkAndDispose(64, 64),
            bake(64, 1).shrinkAndDispose(8, 8),
            bake(512, 2).shrinkAndDispose(16, 16),
          )
        : KeplerTextures._(bake(1024, 0), bake(64, 1), bake(512, 2));
  }

  /// Textures of one black texel each, for a scene without Kepler planets.
  /// The shader needs an image for each sampler.
  factory KeplerTextures.blank() =>
      KeplerTextures._(blankImage(), blankImage(), blankImage());

  /// The clouds in red, the land in green, and in blue how much land is
  /// dry and how much the clouds swirl.
  final Image surface;

  /// Noise in each channel, for the ripples on the oceans.
  final Image noise;

  /// Dark patches in the land.
  final Image detail;

  @override
  List<Image> get images => [surface, noise, detail];

  @override
  void setSizes(FragmentShader shader) => shader
      .getUniformVec3('uTextureSizes')
      .set(
        surface.width.toDouble(),
        noise.width.toDouble(),
        detail.width.toDouble(),
      );

  void dispose() {
    surface.dispose();
    noise.dispose();
    detail.dispose();
  }
}
