import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show HSVColor;

import '../../space/rgb.dart';
import 'sky_palette.dart';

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
List<Ramp> sceneRampsAt(double skyColorfulness, SkyPalette skyPalette) {
  final nebula = nebulaRampsAt(skyColorfulness, skyPalette);
  return [
    // Start the disk at the darkest sky. Without this, a color a little darker
    // than the sky takes the disk's darkest tone, and outlines clouds.
    [nebula.first.first, ..._fire.skip(1)],
    ...nebula,
  ];
}

/// The cold ramp and the warm one: [skyPalette] turned to blue, and
/// [skyPalette]. At a [skyColorfulness] of 0, they have no hues.
List<Ramp> nebulaRampsAt(double skyColorfulness, SkyPalette skyPalette) => [
  for (final coldTurn in const [_coldPuffTurn, 0.0])
    [
      for (final color in skyPalette.puffRamp(coldTurn: coldTurn))
        Color.lerp(color.grayed, color, skyColorfulness)!,
    ],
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

extension on SkyPalette {
  /// [colors] with their shadows turned to [_coldHue] and their lights to
  /// [_warmHue], and then all turned by [coldTurn] degrees to [_coldHue]. The
  /// darkest color stays, because it is the empty sky.
  Ramp puffRamp({required double coldTurn}) {
    final middleTone = colors.length / 2;
    return [
      colors.first,
      for (final (tone, color) in colors.indexed.skip(1))
        color
            .turnedTo(
              tone < middleTone ? _coldHue : _warmHue,
              maxDegrees: ((tone - middleTone) * _hueTurnPerTone).abs(),
            )
            .turnedTo(_coldHue, maxDegrees: coldTurn),
    ];
  }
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

  /// A blue gray of about the same lightness.
  Color get grayed {
    final luminance = 0.2126 * r * r + 0.7152 * g * g + 0.0722 * b * b;
    final gray = math.sqrt(luminance);
    return Color.from(
      alpha: 1,
      red: gray * 0.92,
      green: gray * 0.97,
      blue: gray * 1.1,
    );
  }
}
