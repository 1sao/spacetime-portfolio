import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How the hole's shaders draw the disk as pixel art: the contrast of its
/// pattern, and how its brightest light is held in the range of the tones.
class DrawnDisk {
  const DrawnDisk({
    required this.patternContrast,
    required this.lightKnee,
    required this.untwist,
    required this.glowFlow,
  });

  /// How much the pattern's light and dark parts move apart: the pattern is
  /// raised to 1 plus this power. 0 leaves it as it is.
  final double patternContrast;

  /// The disk's light above which it grows only by its logarithm, in the
  /// light's brightest channel before the grade. 0 leaves the light as it is.
  final double lightKnee;

  /// The share of the pattern's twist that is taken away, from 0 to 1. The
  /// twist winds the pattern into streaks thinner than an art pixel.
  final double untwist;

  /// How much of the glow around the shadow takes the pattern of the gas
  /// behind the hole, from 0 to 1. The pattern turns with the disk.
  final double glowFlow;

  /// The sharp scene's disk.
  static const none = DrawnDisk(
    patternContrast: 0,
    lightKnee: 0,
    untwist: 0,
    glowFlow: 0,
  );

  DrawnDisk copyWith({
    double? patternContrast,
    double? lightKnee,
    double? untwist,
    double? glowFlow,
  }) => DrawnDisk(
    patternContrast: patternContrast ?? this.patternContrast,
    lightKnee: lightKnee ?? this.lightKnee,
    untwist: untwist ?? this.untwist,
    glowFlow: glowFlow ?? this.glowFlow,
  );

  void setOn(FragmentShader shader) => shader
      .getUniformVec4('uDrawnDisk')
      .set(patternContrast, lightKnee, untwist, glowFlow);
}

// TEMP: tuning from the debug panel.
typedef DiskTuning = ({
  DrawnDisk disk,
  double brightness,
  double solidGasExponent,
  int patternTexels,
  double patternCells,
  double glow,
});

final diskTuningProvider = NotifierProvider<DiskTuningNotifier, DiskTuning>(
  DiskTuningNotifier.new,
);

class DiskTuningNotifier extends Notifier<DiskTuning> {
  @override
  DiskTuning build() => (
    disk: const DrawnDisk(
      patternContrast: 0.5,
      lightKnee: 0.5,
      untwist: 0,
      glowFlow: 0.3,
    ),
    brightness: 0.9,
    solidGasExponent: 0.6,
    patternTexels: 48,
    patternCells: 10,
    glow: 1,
  );

  void show(DiskTuning tuning) => state = tuning;
}
