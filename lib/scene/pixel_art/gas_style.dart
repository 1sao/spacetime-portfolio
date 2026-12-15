import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/system/turbulence.dart';
import 'pixel_art.dart';

/// The style of the planets' gas. [GasStyle.flow] without
/// [PixelArtEffect.shapes].
final gasStyleProvider = Provider<GasStyle>(
  (ref) => ref.watch(
    pixelArtProvider.select(
      (pixelArt) =>
          pixelArt != null && pixelArt.effects.contains(PixelArtEffect.shapes)
          ? pixelArt.gasStyle
          : .flow,
    ),
  ),
);

/// How the gas of a ringed planet looks and moves in pixel art.
enum GasStyle {
  /// Bands of color only.
  none,

  /// Flows as in the sharp scene. Most of the movement is too small to see in
  /// art pixels.
  flow,

  /// Flows as [flow] does, with larger shapes and stronger shades.
  swirls,

  /// The gas does not flow. The belts turn at different speeds, as Jupiter's
  /// do.
  belts,

  /// The gas stands still, and the colors run through it: the color cycling of
  /// old games.
  cycling;

  /// Whether the shapes are twice as large as the sharp scene's, so that each
  /// has enough art pixels.
  bool get hasLargeShapes => switch (this) {
    none || flow => false,
    swirls || belts || cycling => true,
  };

  Turbulence turbulenceOf(Turbulence flowing) => switch (this) {
    none => Turbulence.none,
    flow => flowing,
    swirls => Turbulence(
      flow: flowing.flow,
      maxBandShift: flowing.maxBandShift * 1.3,
      contrast: 2,
      maxFlowLength: 1,
      flowCyclesPerTurn: flowing.flowCyclesPerTurn,
    ),
    belts => Turbulence(
      flow: flowing.flow,
      maxBandShift: flowing.maxBandShift,
      contrast: 1.8,
      maxFlowLength: 0,
      flowCyclesPerTurn: 0,
      beltTurnsPerTurn: 1,
    ),
    cycling => Turbulence(
      flow: flowing.flow,
      maxBandShift: flowing.maxBandShift,
      contrast: 0.5,
      maxFlowLength: 0,
      flowCyclesPerTurn: 0,
      shadeCycles: 1,
      shadeCyclesPerTurn: 14,
    ),
  };
}
