import 'dart:ui';

import '../../space/system/body_look.dart';

/// How a planet's shader shades it as pixel art: the edges of its land, its
/// flat colors and the steps of its light.
class DrawnShading {
  const DrawnShading._({
    required this.relief,
    required this.reliefDistance,
    required this.hasFlatColors,
    required this.cloudDensity,
    required this.minCloudCover,
    required this.minBandWeight,
    required this.gasShadeSteps,
    required this.lightSteps,
  });

  /// How much the edges of a Kepler planet's land tilt the surface toward or
  /// away from the light. 0 leaves the surface smooth.
  final double relief;

  /// How far toward the light the edges are read, in planet radii.
  final double reliefDistance;

  final bool hasFlatColors;

  /// With [hasFlatColors], how thick each cloud of a Kepler planet is, from 0
  /// to about 0.5.
  final double cloudDensity;

  /// With [hasFlatColors], the least cover of the sharp scene's clouds, from 0
  /// to about 0.5, where a cloud shows. Less cover shows no cloud.
  final double minCloudCover;

  /// With [hasFlatColors], the least weight of a gas giant's band, from 0 to 1,
  /// where the band shows. Less weight shows the band below it.
  final double minBandWeight;

  /// With [hasFlatColors], the steps of a gas giant's light and dark gas on
  /// each side of its mean shade.
  final double gasShadeSteps;

  /// The steps of the light, or 0 for smooth light.
  final double lightSteps;

  /// The sharp scene's shading.
  static const none = DrawnShading._(
    relief: 0,
    reliefDistance: 0,
    hasFlatColors: false,
    cloudDensity: 0,
    minCloudCover: 0,
    minBandWeight: 0,
    gasShadeSteps: 0,
    lightSteps: 0,
  );

  /// For the plain shapes of pixel art.
  static const plain = DrawnShading._(
    relief: 1,
    reliefDistance: 0.04,
    hasFlatColors: true,
    cloudDensity: 0.12,
    minCloudCover: 0.1,
    minBandWeight: 0.05,
    gasShadeSteps: 4,
    lightSteps: 3,
  );

  void setOn(FragmentShader shader, BodyLook look) {
    if (look is FlatLook) return;
    shader
        .getUniformVec4('uDrawnShading')
        .set(relief, hasFlatColors ? 1 : 0, lightSteps, reliefDistance);
    switch (look) {
      case KeplerLook():
        shader.getUniformVec2('uDrawnClouds').set(cloudDensity, minCloudCover);
      case RingedLook():
        shader.getUniformVec2('uDrawnGas').set(minBandWeight, gasShadeSteps);
      case FlatLook():
    }
  }
}
