import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show HSVColor;

import '../../space/rgb.dart';
import 'sky_palette.dart';
import 'sky_style.dart';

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

const _blue = [
  Color(0xFF07060D),
  Color(0xFF0B1026),
  Color(0xFF17224C),
  Color(0xFF273A78),
  Color(0xFF4058A4),
  Color(0xFF7D9BE0),
  Color(0xFFC9E2FF),
  Color(0xFFFFF6DC),
];

/// The colors of the sky's clouds, which are dark.
const _teal = [
  Color(0xFF07060D),
  Color(0xFF081822),
  Color(0xFF11334A),
  Color(0xFF1E5876),
];

const _violet = [
  Color(0xFF07060D),
  Color(0xFF110D24),
  Color(0xFF221B3F),
  Color(0xFF43306E),
];

const _plum = [
  Color(0xFF07060D),
  Color(0xFF1E0B14),
  Color(0xFF3B1627),
  Color(0xFF6C2A44),
];

/// A sky without hues: only the blue of a dark night.
const _dusk = [
  Color(0xFF07060D),
  Color(0xFF0E0F1C),
  Color(0xFF1B1D33),
  Color(0xFF30345A),
];

/// The night of [SkyStyle.drawn], from its darkest sky over navy and violet to
/// the plum of the brightest clouds. Its lightness grows in even steps, and
/// stays below the hole's, so that the hole's light keeps its own colors.
const _night = [
  Color(0xFF06070F),
  Color(0xFF12152E),
  Color(0xFF221F48),
  Color(0xFF3B2A5A),
  Color(0xFF62365F),
  Color(0xFF8A4A6A),
];

/// [_night] without its hues: the same steps of lightness in a blue gray.
const _grayNight = [
  Color(0xFF06070F),
  Color(0xFF12162B),
  Color(0xFF1E2240),
  Color(0xFF2D3054),
  Color(0xFF404367),
  Color(0xFF595C80),
];

/// The hole's disk with [SkyStyle.puffs], after the darkest sky. Its darker
/// tones turn to a deep magenta, so that its edge goes well with a dark sky.
const _ember = [
  Color(0xFF34082E),
  Color(0xFF6A1034),
  Color(0xFFA8261C),
  Color(0xFFE0642A),
  Color(0xFFFFC27A),
  Color(0xFFFFF4E0),
];

/// The hole and its disk, the jets, and then the sky. With [SkyStyle.puffs],
/// the star layer draws the jets, so they have no ramp here.
List<Ramp> sceneRampsAt(
  double skyColorfulness,
  SkyStyle skyStyle,
  SkyPalette skyPalette,
) {
  final nebula = nebulaRampsAt(skyColorfulness, skyStyle, skyPalette);
  return [
    // The disk starts at the darkest sky. Without this, a color a little
    // darker than the sky takes the disk's darkest tone, and outlines clouds.
    if (skyStyle == .puffs)
      [nebula.first.first, ..._ember]
    else ...const [_fire, _blue],
    ...nebula,
  ];
}

/// From cold to warm. At a [skyColorfulness] of 0, they have no hues. At 1,
/// they go from teal over violet to plum, or for [SkyStyle.drawn] the one ramp
/// goes from navy to plum, and for [SkyStyle.puffs] the two ramps are
/// [skyPalette] turned to blue and [skyPalette].
List<Ramp> nebulaRampsAt(
  double skyColorfulness,
  SkyStyle skyStyle,
  SkyPalette skyPalette,
) => [
  if (skyStyle == .drawn)
    [
      for (final (tone, color) in _grayNight.indexed)
        Color.lerp(color, _night[tone], skyColorfulness)!,
    ]
  else if (skyStyle == .puffs)
    for (final coldTurn in const [_coldPuffTurn, 0.0])
      [
        for (final color in skyPalette.puffRamp(coldTurn: coldTurn))
          Color.lerp(color.grayed, color, skyColorfulness)!,
      ]
  else
    for (final ramp in const [_teal, _violet, _plum])
      [
        for (final (tone, color) in _dusk.indexed)
          Color.lerp(color, ramp[tone], skyColorfulness)!,
      ],
];

/// The hue that shadows and cold puffs of [SkyStyle.puffs] turn to: a blue
/// violet. In degrees, as [HSVColor.hue] gives it.
const _coldHue = 250.0;

/// The hue that the lights of [SkyStyle.puffs] turn to: an orange. In
/// degrees, as [HSVColor.hue] gives it.
const _warmHue = 40.0;

/// How far each tone of [SkyStyle.puffs] turns from its palette's hue, in
/// degrees for each tone from the middle tone.
const _hueTurnPerTone = 12.0;

/// How far the colors of the cold puffs of [SkyStyle.puffs] turn to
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
