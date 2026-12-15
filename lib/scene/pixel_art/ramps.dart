import 'dart:ui';

import '../../space/rgb.dart';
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

/// The clouds of [SkyStyle.puffs], from the darkest sky to the lit side of
/// the lightest puffs: a muted mauve in even steps of lightness.
const _mauve = [
  Color(0xFF120A1C),
  Color(0xFF2A1A36),
  Color(0xFF452A55),
  Color(0xFF6A4174),
  Color(0xFF956394),
];

/// [_mauve] without its hues: the same steps of lightness in a blue gray.
const _grayMauve = [
  Color(0xFF120A1C),
  Color(0xFF1D232B),
  Color(0xFF323841),
  Color(0xFF4D545E),
  Color(0xFF717883),
];

/// The hole's disk with [SkyStyle.puffs]. Its darker tones turn to a deep
/// magenta, so that its edge goes well with the mauve sky. Its darkest tone is
/// the darkest sky's: without this, a color a little darker than the sky takes
/// the hole's darkest tone, and outlines the clouds.
const _ember = [
  Color(0xFF120A1C),
  Color(0xFF34082E),
  Color(0xFF6A1034),
  Color(0xFFA8261C),
  Color(0xFFE0642A),
  Color(0xFFFFC27A),
  Color(0xFFFFF4E0),
];

/// The hole and its disk, the jets, and then the sky. With [SkyStyle.puffs],
/// the star layer draws the jets, so they have no ramp here.
List<Ramp> sceneRampsAt(double skyColorfulness, SkyStyle skyStyle) => [
  ...skyStyle == .puffs ? const [_ember] : const [_fire, _blue],
  ...nebulaRampsAt(skyColorfulness, skyStyle),
];

/// From cold to warm. At a [skyColorfulness] of 0, they have no hues. At 1,
/// they go from teal over violet to plum, or for [SkyStyle.drawn] and
/// [SkyStyle.puffs] the one ramp goes from navy to plum or is mauve.
List<Ramp> nebulaRampsAt(double skyColorfulness, SkyStyle skyStyle) => [
  if (skyStyle case .drawn || .puffs)
    [
      for (final (tone, color)
          in (skyStyle == .drawn ? _grayNight : _grayMauve).indexed)
        Color.lerp(
          color,
          (skyStyle == .drawn ? _night : _mauve)[tone],
          skyColorfulness,
        )!,
    ]
  else
    for (final ramp in const [_teal, _violet, _plum])
      [
        for (final (tone, color) in _dusk.indexed)
          Color.lerp(color, ramp[tone], skyColorfulness)!,
      ],
];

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
