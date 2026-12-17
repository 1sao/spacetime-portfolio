import 'dart:ui';

import 'package:flutter/painting.dart' show HSVColor;

import 'ramp.dart';

/// The ramps of the hole's layer: the disk's, and then the sky's.
final List<Ramp> holeLayerRamps = [_diskRamp, skyRamps.cold, skyRamps.warm];

typedef SkyRamps = ({Ramp cold, Ramp warm});

/// The sky's cold and warm ramps, which the nebula is baked from.
final SkyRamps skyRamps = (
  cold: _hueShiftedSkyRamp(extraDegreesTowardCold: 30),
  warm: _hueShiftedSkyRamp(extraDegreesTowardCold: 0),
);

const _emptySkyColor = Color(0xFF120A1C);

// Start the disk at the empty sky. Without this, a color a little darker than
// the sky takes the disk's darkest art color, and outlines clouds.
const _diskRamp = Ramp([
  _emptySkyColor,
  Color(0xFF1A0A10),
  Color(0xFF3A1218),
  Color(0xFF74211F),
  Color(0xFFC4472B),
  Color(0xFFF2913D),
  Color(0xFFFFD27A),
  Color(0xFFFFF6DC),
]);

/// From the empty sky to the lit side of the lightest puffs.
const _skyRampBeforeHueShift = Ramp([
  _emptySkyColor,
  Color(0xFF2A1A36),
  Color(0xFF452A55),
  Color(0xFF6A4174),
  Color(0xFF956394),
]);

/// The hue that the sky's shadows and cold ramp shift toward: a blue violet.
/// In degrees, as [HSVColor.hue] gives it.
const _coldHue = 250.0;

/// The hue that the sky's lights shift toward: an orange. In degrees, as
/// [HSVColor.hue] gives it.
const _warmHue = 40.0;

/// The most that each art color of the sky's ramps shifts from its hue, in
/// degrees for each tone between it and the middle tone.
const _hueShiftPerTone = 12.0;

/// [_skyRampBeforeHueShift] with its shadows shifted toward [_coldHue] and its
/// lights toward [_warmHue], and then up to [extraDegreesTowardCold] more
/// toward [_coldHue]. The empty sky does not shift.
Ramp _hueShiftedSkyRamp({required double extraDegreesTowardCold}) {
  final artColors = _skyRampBeforeHueShift.artColors;
  final middleTone = artColors.length / 2;
  return Ramp([
    // Keep the empty sky's color, because every ramp of the hole's layer
    // starts at it.
    _emptySkyColor,
    for (final (tone, color) in artColors.indexed.skip(1))
      color
          .hueShiftedToward(
            tone < middleTone ? _coldHue : _warmHue,
            maxDegrees: ((tone - middleTone) * _hueShiftPerTone).abs(),
          )
          .hueShiftedToward(_coldHue, maxDegrees: extraDegreesTowardCold),
  ]);
}

extension on Color {
  /// This color with its hue shifted toward [hue], by [maxDegrees] at most.
  Color hueShiftedToward(double hue, {required double maxDegrees}) {
    final hsv = HSVColor.fromColor(this);
    final toHue = (hue - hsv.hue + 540) % 360 - 180;
    final shift = toHue.clamp(-maxDegrees, maxDegrees);
    return hsv.withHue((hsv.hue + shift) % 360).toColor();
  }
}
