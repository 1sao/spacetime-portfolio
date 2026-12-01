import 'dart:math' as math;

import 'package:riverpod/riverpod.dart';

import '../../space/range.dart';
import '../../space/rgb.dart';

/// How the scene is drawn: the hole, and how the bodies are lit.
class Looks {
  const Looks({this.hole = const HoleLook(), this.lighting = const Lighting()});

  final HoleLook hole;
  final Lighting lighting;
}

const siteLooks = Looks();

final looksProvider = Provider<Looks>((ref) => siteLooks);

/// How the bodies are lit.
///
/// A body's phase is the angle from the hole to the camera, seen from the
/// body, in rad. At 0, both are in the same direction. At π, the hole is
/// exactly behind the body.
class Lighting {
  const Lighting({
    this.direct = const Rgb(1, 0.9, 0.8),
    this.ambient = const Rgb(0.022, 0.026, 0.04),
    this.rim = 1,
    this.mainLightAngles = const Range(1.32, 1.43),
    this.eclipsePhases = const Range(math.pi * 5 / 6, math.pi),
    this.backlitPhases = const Range(1.47, 2.42),
    this.maxNightSideReach = 0.35,
    this.backlitFillLightStrength = 0.1,
    this.eclipseFillLightStrength = 0.22,
    this.fillLightHeight = 0.6,
    this.glintRim = 0.6,
  });

  /// The color of the main light and the fill light.
  final Rgb direct;

  /// Light that reaches every side of a body, so its night side is not
  /// black.
  final Rgb ambient;

  /// How much brighter the ambient light is at a body's edge.
  final double rim;

  /// The limits of the angle from the main light to the camera, seen from the
  /// body, in rad. Up to the start, the light is at the hole. The angle never
  /// passes the end.
  final Range mainLightAngles;

  /// The main light fades out over these phases.
  final Range eclipsePhases;

  /// Over these phases, the fill light fades in, and the main light wraps
  /// around to the night side. Past them, the body is backlit.
  final Range backlitPhases;

  /// How far the main light wraps around to the night side of a backlit body:
  /// 0 is not at all, 1 is all the way.
  final double maxNightSideReach;

  /// How bright the fill light is on a backlit body, as a fraction of [direct].
  final double backlitFillLightStrength;

  /// How bright the fill light is when the hole is exactly behind the body, as
  /// a fraction of [direct].
  final double eclipseFillLightStrength;

  /// How high above the camera the fill light is: 0 is level with it, 1 is 45°
  /// up.
  final double fillLightHeight;

  /// How bright the edge of a Kepler planet is when the hole is behind it.
  final double glintRim;
}

/// How the hole and its disk are drawn, from nethe550's "Black Hole"
/// (`shaders/include/hole.glsl`). Its size is in
/// `lib/space/system/system.dart`.
class HoleLook {
  const HoleLook({
    this.pull = 0.0025,
    this.diskInnerColor = const Rgb(1, 0.8, 0.6),
    this.diskOuterColor = const Rgb(0.5, 0.46, 0.4),
    this.diskBrightness = 0.75,
    this.jetColor = const Rgb(0.5, 0.7, 0.99),
    this.jetBrightness = 0.0015,
    this.jetLength = 16,
    this.glowColor = const Rgb(1, 0.9, 0.85),
    this.tint = const Rgb(1, 0.9, 0.85),
    this.contrast = const Rgb(1.5, 1.6, 1.7),
  });

  /// How strongly the hole bends light: the turn of a ray, in rad, for each
  /// step of 0.02 at 1 hole unit (see `shaders/include/hole.glsl`) from the
  /// hole, before it fades toward the edge of the sphere it bends light in. A
  /// weak pull bends the rays just outside the shadow little. A pull that is
  /// too strong catches some of them before they leave the sphere, which shows
  /// as a ragged edge around the shadow.
  final double pull;

  /// The disk's color near the hole and farther out.
  final Rgb diskInnerColor;
  final Rgb diskOuterColor;

  final double diskBrightness;

  /// The color and brightness of the jets along the disk's axis.
  final Rgb jetColor;
  final double jetBrightness;

  /// How far the jets reach from the hole, in world units. They fade out
  /// over the second half of it.
  final double jetLength;

  /// The color of the glow around the hole. Its brightness comes from the
  /// pull.
  final Rgb glowColor;

  /// The color that the hole's light is multiplied by.
  final Rgb tint;

  /// The power that each channel of the hole's light is raised to: above
  /// 1, dim light dims more than bright light.
  final Rgb contrast;
}
