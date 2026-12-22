import 'dart:ui';

import 'package:flutter/painting.dart' show HSVColor;

import '../ramp.dart';

/// The seed of the nebula's noises and puffs. Each seed gives another sky.
const nebulaSeed = 4;

/// The tones of each sky ramp, from the empty sky to the lightest. Equal to
/// skyToneCount in `shaders/include/sky/sky_image.glsl`.
const skyToneCount = 5;

typedef SkyRamps = ({Ramp cold, Ramp warm});

/// The sky's cold and warm ramps, which give the nebula its colors.
final SkyRamps skyRamps = (
  cold: _hueShiftedSkyRamp(extraDegreesTowardCold: 30),
  warm: _hueShiftedSkyRamp(extraDegreesTowardCold: 0),
);

/// The color of the sky where no cloud is.
const emptySkyColor = Color(0xFF120A1C);

/// From the empty sky to the lit side of the lightest puffs.
const _skyRampBeforeHueShift = Ramp([
  emptySkyColor,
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
    // Keep the empty sky's color, so that the empty sky has one color in both
    // ramps and in the hole's shadow.
    emptySkyColor,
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
