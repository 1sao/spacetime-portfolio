import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart' show Vector3;

import 'sky_noise.dart';

/// How the nebula looks: everything that a pixel artist would change about
/// it.
class NebulaLook {
  const NebulaLook({
    required this.cellsAcrossFace,
    required this.clouds,
    required this.cloudStrength,
    required this.detailStrength,
    required this.coarseFactor,
    required this.warmth,
    required this.band,
    required this.sideLight,
    required this.puffs,
    required this.puffFactor,
    required this.shareOfSkyPerTone,
  });

  /// The nebula over the Landing.
  static final landing = NebulaLook(
    cellsAcrossFace: 192,
    clouds: const NoiseLook(seed: 4, largestShapeSize: 0.5, layerCount: 5),
    cloudStrength: 1.5,
    detailStrength: 0.5,
    coarseFactor: 4,
    warmth: const NoiseLook(seed: 8, largestShapeSize: 0.8, layerCount: 2),
    band: BandLook(
      // A great circle that crosses the Landing from its lower left to its
      // upper right, moved a little above the hole.
      normal: Vector3(0.342, -0.933, -0.112),
      offset: -0.2,
      width: 0.25,
      strength: 1.2,
    ),
    sideLight: SideLightLook(
      // The upper left of the Landing.
      toLight: Vector3(-0.707, 0.702, 0.084),
      readDistance: 0.02,
      strength: 30,
    ),
    puffs: PuffLook(
      puffsAcrossFace: 56,
      seed: 7,
      minRadius: 0.72 * math.pi / 180,
      maxRadius: 2 * math.pi / 180,
      maxHueChange: 0.3,
      // Past the upper left of the Landing, a little behind the camera.
      lightSource: Vector3(-0.725, 0.661, -0.194),
      lightAngle: 50 * math.pi / 180,
      strength: 1.6,
      shadeStrength: 1,
    ),
    puffFactor: 2,
    shareOfSkyPerTone: const [0.55, 0.2, 0.13, 0.095, 0.025],
  );

  /// The cells across a face of the clouds' light.
  final int cellsAcrossFace;

  /// The large clouds' shapes.
  final NoiseLook clouds;

  /// How much lighter the clouds are for each unit of [clouds]' noise, in
  /// stops: one more stop is twice as much light.
  final double cloudStrength;

  /// How much of the fine detail goes into the clouds' light. At 1, a cell
  /// gets all of the difference between its own light and the large clouds'
  /// light around it. At 0, it gets none.
  final double detailStrength;

  /// The cells of the clouds' light across one of the cells of the large
  /// clouds, the warmth, the band and the side light, which change slowly.
  final int coarseFactor;

  /// Where the clouds are cold and where warm.
  final NoiseLook warmth;

  final BandLook band;
  final SideLightLook sideLight;
  final PuffLook puffs;

  /// The cells of the puffs across one of the cells of the clouds' light.
  final int puffFactor;

  /// The share of the sky that has each tone of the puffs, from the darkest.
  final List<double> shareOfSkyPerTone;
}

/// The settings of a [SkyNoise].
class NoiseLook {
  const NoiseLook({
    required this.seed,
    required this.largestShapeSize,
    required this.layerCount,
  });

  final int seed;
  final double largestShapeSize;
  final int layerCount;

  SkyNoise get noise => SkyNoise(
    seed: seed,
    largestShapeSize: largestShapeSize,
    layerCount: layerCount,
  );
}

/// The band of sky that the clouds gather in.
class BandLook {
  BandLook({
    required this.normal,
    required this.offset,
    required this.width,
    required this.strength,
  });

  /// The normal to the plane of the band's great circle, of length 1.
  final Vector3 normal;

  /// How far along [normal] the band's middle is moved from the great circle.
  final double offset;

  /// How far from its middle the band's light falls to about a third of its
  /// peak, along [normal].
  final double width;

  /// How much lighter a cloud is in the middle of the band than far from it,
  /// in stops.
  final double strength;

  /// The band's light toward [direction], in stops: half of [strength] in
  /// the band's middle, and minus half of it far from the band.
  double lightToward(Vector3 direction) {
    final fromMiddle = (direction.dot(normal) - offset) / width;
    return strength * (math.exp(-fromMiddle * fromMiddle) - 0.5);
  }
}

/// The light from one side, which makes each cloud lighter on the side toward
/// it.
class SideLightLook {
  SideLightLook({
    required this.toLight,
    required this.readDistance,
    required this.strength,
  });

  /// The direction toward the light.
  final Vector3 toLight;

  /// How far toward [toLight] to read the large clouds' light, to find
  /// whether it rises toward the light.
  final double readDistance;

  /// How much lighter a cloud's side toward [toLight] is, for each stop that
  /// the clouds' light rises toward it.
  final double strength;
}

/// The round puffs that a pixel artist builds the clouds of.
class PuffLook {
  PuffLook({
    required this.puffsAcrossFace,
    required this.seed,
    required this.minRadius,
    required this.maxRadius,
    required this.maxHueChange,
    required this.lightSource,
    required this.lightAngle,
    required this.strength,
    required this.shadeStrength,
  });

  /// One puff in each square of a grid of this many squares across a face,
  /// at a random place in it.
  final int puffsAcrossFace;

  /// The seed of the puffs' random places, sizes and hues. The same seed gives
  /// the same puffs on every visit.
  final int seed;

  /// The smallest radius of a puff, in radians.
  final double minRadius;

  /// The largest radius of a puff, in radians.
  final double maxRadius;

  /// The most that a puff's hue differs from the sky's at its middle, from
  /// cold to warm. 1 is about the range from the sky's coldest clouds to its
  /// warmest.
  final double maxHueChange;

  /// The direction of the point that lights the puffs.
  final Vector3 lightSource;

  /// The light's angle from the sky toward the viewer. At 0, the light comes
  /// from behind the viewer, and every puff is lightest in its middle.
  final double lightAngle;

  /// How much lighter a cloud is in the middle of the largest puff than at a
  /// puff's edge, in stops.
  final double strength;

  /// The share of [strength] that a puff's side toward [lightSource] gains,
  /// and that its far side loses.
  final double shadeStrength;
}
