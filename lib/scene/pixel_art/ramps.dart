import 'dart:ui';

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

/// The hole, its disk and the jets, and then the sky. A color without much hue
/// goes to the first ramp.
List<Ramp> sceneRampsAt(double skyColorfulness) => [
  _fire,
  _blue,
  ...nebulaRampsAt(skyColorfulness),
];

/// From cold to warm. At 0, all are the same blue. At 1, they go from teal over
/// violet to plum.
List<Ramp> nebulaRampsAt(double skyColorfulness) => [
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
