import 'dart:ui';

import 'package:flutter/painting.dart' show HSVColor;

import '../../space/rgb.dart';

/// The colors of one material, from its shadow to its brightest light. The hue
/// turns as they get lighter: shadows are cold and lights are warm.
typedef Ramp = List<Color>;

const _fire = [
  Color(0xFF07060D),
  Color(0xFF1A0A10),
  Color(0xFF3A1218),
  Color(0xFF74211F),
  Color(0xFFC4472B),
  Color(0xFFF2913D),
  Color(0xFFFFD27A),
  Color(0xFFFFF6DC),
];

/// The hole and its disk, and then the sky.
final List<Ramp> sceneRamps = [
  // Start the disk at the darkest sky. Without this, a color a little darker
  // than the sky takes the disk's darkest tone, and outlines clouds.
  [_skyColors.first, ..._fire.skip(1)],
  ...nebulaRamps,
];

/// The cold ramp and the warm one: the puff ramp turned by [_coldPuffTurn]
/// degrees to [_coldHue], and the puff ramp.
final List<Ramp> nebulaRamps = [
  for (final coldTurn in const [_coldPuffTurn, 0.0])
    _puffRamp(coldTurn: coldTurn),
];

/// The colors of the sky's puffs, muted purples from the darkest sky to the
/// lit side of the lightest puffs. They have five tones in about even steps of
/// lightness, and their hue turns as they get lighter, as a pixel artist's
/// ramp does.
const _skyColors = [
  Color(0xFF120A1C),
  Color(0xFF2A1A36),
  Color(0xFF452A55),
  Color(0xFF6A4174),
  Color(0xFF956394),
];

/// The hue that shadows and cold puffs of the sky turn to: a blue
/// violet. In degrees, as [HSVColor.hue] gives it.
const _coldHue = 250.0;

/// The hue that the lights of the sky's puffs turn to: an orange. In
/// degrees, as [HSVColor.hue] gives it.
const _warmHue = 40.0;

/// How far each tone of the sky's puffs turns from its palette's hue, in
/// degrees for each tone from the middle tone.
const _hueTurnPerTone = 12.0;

/// How far the colors of the sky's cold puffs turn to
/// [_coldHue], in degrees.
const _coldPuffTurn = 30.0;

/// [_skyColors] with their shadows turned to [_coldHue] and their lights to
/// [_warmHue], and then all turned by [coldTurn] degrees to [_coldHue]. The
/// darkest color stays, because it is the empty sky.
Ramp _puffRamp({required double coldTurn}) {
  final middleTone = _skyColors.length / 2;
  return [
    _skyColors.first,
    for (final (tone, color) in _skyColors.indexed.skip(1))
      color
          .turnedTo(
            tone < middleTone ? _coldHue : _warmHue,
            maxDegrees: ((tone - middleTone) * _hueTurnPerTone).abs(),
          )
          .turnedTo(_coldHue, maxDegrees: coldTurn),
  ];
}

extension BlendedRamp on Ramp {
  /// The color at [tone], in colors from the first.
  Rgb colorAt(double tone) {
    final darker = tone.floor().clamp(0, length - 2);
    final color = Color.lerp(
      this[darker],
      this[darker + 1],
      (tone - darker).clamp(0.0, 1.0),
    )!;
    return Rgb(color.r, color.g, color.b);
  }
}

extension on Color {
  /// This color with its hue turned to [hue], by [maxDegrees] at most.
  Color turnedTo(double hue, {required double maxDegrees}) {
    final hsv = HSVColor.fromColor(this);
    final toHue = (hue - hsv.hue + 540) % 360 - 180;
    final turn = toHue.clamp(-maxDegrees, maxDegrees);
    return hsv.withHue((hsv.hue + turn) % 360).toColor();
  }
}
