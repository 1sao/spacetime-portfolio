import 'dart:ui';

/// The colors of one material, from its shadow to its brightest light. The hue
/// turns as they get lighter: shadows are cold and lights are warm.
typedef Ramp = List<Color>;

/// The hole, its disk and the jets, and the sky. A color without much hue goes
/// to the first ramp.
const sceneRamps = <Ramp>[
  [
    Color(0xFF07060D),
    Color(0xFF150B1C),
    Color(0xFF321229),
    Color(0xFF6E1F2B),
    Color(0xFFC4472B),
    Color(0xFFF2913D),
    Color(0xFFFFD27A),
    Color(0xFFFFF6DC),
  ],
  [
    Color(0xFF07060D),
    Color(0xFF0F0F25),
    Color(0xFF1E1F4A),
    Color(0xFF2F3372),
    Color(0xFF44509B),
    Color(0xFF7D9BE0),
    Color(0xFFC9E2FF),
    Color(0xFFFFF6DC),
  ],
];
