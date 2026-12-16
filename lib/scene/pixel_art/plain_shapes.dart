import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/rgb.dart';
import '../../space/system/body_look.dart';
import '../../space/system/turbulence.dart';
import '../render/looks.dart';
import 'drawn_bodies.dart';
import 'pixel_art.dart';

/// Whether the scene has the shapes of [PixelArtEffect.shapes].
final hasPlainShapesProvider = Provider<bool>(
  (ref) => ref.watch(
    pixelArtProvider.select(
      (pixelArt) => pixelArt?.effects.contains(PixelArtEffect.shapes) ?? false,
    ),
  ),
);

extension PlainHole on HoleLook {
  /// Dimmer, so that the disk shows its rings of color, not one white area.
  HoleLook get plain => plainAt(0.32, glow: 1);

  // TEMP
  HoleLook plainAt(double brightness, {required double glow}) => HoleLook(
    pull: pull,
    diskInnerColor: diskInnerColor,
    diskOuterColor: diskOuterColor,
    diskBrightness: diskBrightness * brightness,
    glowColor: Rgb(
      glowColor.red * glow,
      glowColor.green * glow,
      glowColor.blue * glow,
    ),
    tint: tint,
    contrast: contrast,
  );
}

extension PlainBody on BodyLook {
  BodyLook get plain => switch (drawnBodies[this]?.look) {
    final RingedLook look => look.withTurbulence(look.turbulence.swirling),
    final look => look ?? this,
  };
}

extension on Turbulence {
  /// With stronger shades, and flows no longer than a shape, so that the
  /// shapes show in art pixels.
  Turbulence get swirling => Turbulence(
    flow: flow,
    maxBandShift: maxBandShift * 1.3,
    contrast: 2,
    maxFlowLength: 1,
    flowCyclesPerTurn: flowCyclesPerTurn,
  );
}

extension PlainLighting on Lighting {
  /// More light on the night side, so that its few tones still show the
  /// planet's surface.
  Lighting get plain => Lighting(
    direct: direct,
    ambient: Rgb(ambient.red * 2.5, ambient.green * 2.5, ambient.blue * 2.5),
    rim: rim * 0.4,
    mainLightAngles: mainLightAngles,
    eclipsePhases: eclipsePhases,
    backlitPhases: backlitPhases,
    maxNightSideReach: 0.6,
    backlitFillLightStrength: 0.26,
    eclipseFillLightStrength: 0.3,
    fillLightHeight: fillLightHeight,
    glintRim: glintRim,
  );
}
