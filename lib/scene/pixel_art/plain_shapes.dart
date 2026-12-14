import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/system/body_look.dart';
import '../../space/system/turbulence.dart';
import '../render/looks.dart';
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
  HoleLook get plain => HoleLook(
    pull: pull,
    diskInnerColor: diskInnerColor,
    diskOuterColor: diskOuterColor,
    diskBrightness: diskBrightness * 0.45,
    jetColor: jetColor,
    jetBrightness: jetBrightness * 0.6,
    jetLength: jetLength,
    glowColor: glowColor,
    tint: tint,
    contrast: contrast,
  );
}

extension PlainBody on BodyLook {
  /// A few wide bands, with little gas to bend them.
  BodyLook get plain => switch (this) {
    final RingedLook look => RingedLook(
      base: look.base,
      wideBand: look.wideBand,
      thinBand: look.thinBand,
      darkBand: look.darkBand,
      bandFrequencies: look.bandFrequencies,
      rim: look.rim,
      absorption: look.absorption,
      ringColor: look.ringColor,
      ringStripeColor: look.ringStripeColor,
      ringLayout: look.ringLayout,
      ringFrequencies: look.ringFrequencies,
      // The plain sky is darker, so faint rings would not show.
      ringOpacity: look.ringOpacity * 1.8,
      turbulence: Turbulence(
        flow: look.turbulence.flow,
        maxBandShift: look.turbulence.maxBandShift * 0.35,
        contrast: look.turbulence.contrast * 0.25,
        maxFlowLength: look.turbulence.maxFlowLength,
        flowCyclesPerTurn: look.turbulence.flowCyclesPerTurn,
      ),
    ),
    final look => look,
  };
}
