import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart';

import '../../../space/range.dart';
import '../looks.dart';

/// The light on a body: a main light and a fill light.
///
/// The main light is usually at the hole. A body in front of the hole would
/// look black, so its main light moves to the side, and a weak fill light
/// shines from the camera's direction.
class BodyLight {
  const BodyLight._({
    required this.mainLightPosition,
    required this.mainLightStrength,
    required this.nightSideReach,
    required this.fillLightStrength,
  });

  factory BodyLight.of(
    Vector3 bodyCenter, {
    required Vector3 cameraPosition,
    required Lighting lighting,
  }) {
    final toHole = -bodyCenter.normalized();
    final toCamera = (cameraPosition - bodyCenter).normalized();
    final cosine = toHole.dot(toCamera).clamp(-1.0, 1.0);
    final phase = math.acos(cosine);

    final mainLightAngle = lighting.mainLightAngles.softlyLimited(phase);
    // When the hole is exactly behind the body, the main light switches sides.
    // It must be off then, so that the switch is not seen.
    final mainLightStrength =
        1 - lighting.eclipsePhases.smoothFractionAt(phase);
    final backlitFraction = lighting.backlitPhases.smoothFractionAt(phase);
    final toSide = (toHole - toCamera * cosine).normalized();
    return BodyLight._(
      mainLightPosition: mainLightAngle == phase
          ? Vector3.zero()
          : bodyCenter +
                (toCamera * math.cos(mainLightAngle) +
                        toSide * math.sin(mainLightAngle)) *
                    bodyCenter.length,
      mainLightStrength: mainLightStrength,
      nightSideReach: backlitFraction * lighting.maxNightSideReach,
      fillLightStrength:
          backlitFraction *
          mix(
            lighting.eclipseFillLightStrength,
            lighting.backlitFillLightStrength,
            mainLightStrength,
          ),
    );
  }

  final Vector3 mainLightPosition;

  /// Usually 1, and 0 when the hole is exactly behind the body.
  final double mainLightStrength;

  /// How far the main light wraps around to the night side: 0 is not at all,
  /// 1 is all the way.
  final double nightSideReach;

  final double fillLightStrength;
}

extension on Range {
  /// Returns [value] up to [start]. Above that, the result grows more and more
  /// slowly, and never passes [end].
  double softlyLimited(double value) => value <= start
      ? value
      : start + length * (1 - math.exp(-(value - start) / length));

  double smoothFractionAt(double value) => smoothStep(start, end, value);
}
