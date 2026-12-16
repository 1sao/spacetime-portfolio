import 'dart:ui';

/// How the hole's shaders draw the disk as pixel art: the contrast of its
/// pattern, how its brightest light keeps its tones, and the gas in the glow
/// around the shadow.
class DrawnDisk {
  const DrawnDisk._({
    required this.patternContrast,
    required this.lightKnee,
    required this.glowFlow,
  });

  /// How far the pattern's light and dark parts move apart: the shader raises
  /// the pattern to 1 plus this power. 0 leaves the pattern as it is.
  final double patternContrast;

  /// The light, in its brightest channel before the grade, above which the
  /// disk's light grows only by its logarithm. 0 leaves the light as it is.
  final double lightKnee;

  /// How much of the glow around the shadow takes the pattern of the gas
  /// behind the hole, from 0 to 1. The pattern turns with the disk.
  final double glowFlow;

  /// The sharp scene's disk.
  static const none = DrawnDisk._(
    patternContrast: 0,
    lightKnee: 0,
    glowFlow: 0,
  );

  /// For the plain shapes of pixel art, so that the gas shows its flow.
  static const plain = DrawnDisk._(
    patternContrast: 0.5,
    lightKnee: 0.5,
    glowFlow: 0.3,
  );

  void setOn(FragmentShader shader) => shader
      .getUniformVec3('uDrawnDisk')
      .set(patternContrast, lightKnee, glowFlow);
}
