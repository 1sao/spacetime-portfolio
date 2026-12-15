import 'dart:ui';

import '../../../space/system/turbulence.dart';
import '../../pixel_art/small_texture.dart';
import '../shader/baked_image.dart';
import '../shader/blank_image.dart';
import '../shader/checked_uniforms.dart';
import 'planet_textures.dart';

const gasTexturesAsset = 'shaders/gas_textures.frag';

/// The textures that `shaders/include/gas_flow.glsl` reads. Those of both flows
/// must have the same sizes.
class GasTextures implements PlanetTextures {
  const GasTextures({required this.streaks, required this.vortices});

  /// Draws the textures with [program], `shaders/gas_textures.frag`.
  ///
  /// Plain ones have so few texels that only the larger shapes are left.
  /// [shapeSize] is how large the shapes are, compared with the usual ones.
  factory GasTextures.bake(
    FragmentProgram program, {
    bool isPlain = false,
    double shapeSize = 1,
  }) {
    GasFlowTextures bake(GasFlow flow) => GasFlowTextures._bake(
      program,
      flow,
      isPlain: isPlain,
      shapeSize: shapeSize,
    );
    return GasTextures(streaks: bake(.streaks), vortices: bake(.vortices));
  }

  /// Textures of one black texel each, for a scene without ringed planets.
  /// The shader needs an image for each sampler.
  GasTextures.blank()
    : this(streaks: GasFlowTextures.blank(), vortices: GasFlowTextures.blank());

  final GasFlowTextures streaks;
  final GasFlowTextures vortices;

  @override
  List<Image> get images => [
    streaks.pattern,
    streaks.velocity,
    vortices.pattern,
    vortices.velocity,
  ];

  @override
  void setSizes(FragmentShader shader) => shader
      .getUniformVec2('uGasTextureWidths')
      .set(streaks.pattern.width.toDouble(), streaks.velocity.width.toDouble());

  void dispose() {
    streaks.dispose();
    vortices.dispose();
  }
}

/// The textures of one gas flow.
class GasFlowTextures {
  const GasFlowTextures({required this.pattern, required this.velocity});

  factory GasFlowTextures._bake(
    FragmentProgram program,
    GasFlow flow, {
    required bool isPlain,
    required double shapeSize,
  }) {
    Image bake(_TextureKind kind, {required int columns, required int rows}) {
      // With the border of one texel on the left and right.
      final width = columns + 2;
      final shader = program.fragmentShader();
      shader
          .getUniformVec2('uResolution')
          .set(width.toDouble(), rows.toDouble());
      shader.getSingleUniformFloat('uFlow').set(flow.shaderValue);
      shader.getSingleUniformFloat('uKind').set(kind.shaderValue);
      shader.getSingleUniformFloat('uShapeSize').set(shapeSize);
      return shader.bakeAndDispose(width, rows);
    }

    final pattern = bake(_TextureKind.pattern, columns: 1024, rows: 512);
    return GasFlowTextures(
      pattern: isPlain
          ? pattern.shrinkAndDispose(128, 64, hasRowBorder: false)
          : pattern,
      velocity: bake(_TextureKind.velocity, columns: 256, rows: 128),
    );
  }

  GasFlowTextures.blank() : this(pattern: blankImage(), velocity: blankImage());

  /// The gas at rest: how far it shifts the bands along the planet's axis,
  /// and how much lighter or darker it makes them.
  final Image pattern;

  final Image velocity;

  void dispose() {
    pattern.dispose();
    velocity.dispose();
  }
}

enum _TextureKind {
  pattern,
  velocity;

  double get shaderValue => switch (this) {
    pattern => 0,
    velocity => 1,
  };
}

/// The flow's number in the gas shaders.
extension GasFlowShaderValue on GasFlow {
  double get shaderValue => switch (this) {
    GasFlow.streaks => 0,
    GasFlow.vortices => 1,
  };
}
