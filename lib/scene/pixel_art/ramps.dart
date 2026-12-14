import 'dart:ui';

import '../../space/rgb.dart';

/// The colors of one material, from its shadow to its brightest light. The hue
/// turns as they get lighter: shadows are cold and lights are warm.
typedef Ramp = List<Color>;

const _fire = [
  Color(0xFF07060D),
  Color(0xFF150B1C),
  Color(0xFF321229),
  Color(0xFF6E1F2B),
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

const _violet = [
  Color(0xFF07060D),
  Color(0xFF140A22),
  Color(0xFF29123C),
  Color(0xFF4A1F5C),
  Color(0xFF7E3A86),
];

const _teal = [
  Color(0xFF07060D),
  Color(0xFF0A141F),
  Color(0xFF0F2735),
  Color(0xFF164653),
  Color(0xFF2B7A80),
];

/// The hole, its disk and the jets, and the sky. A color without much hue goes
/// to the first ramp.
const sceneRamps = <Ramp>[_fire, _blue, _violet, _teal];

/// From cold to warm.
const nebulaRamps = <Ramp>[_teal, _blue, _violet, _fire];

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
