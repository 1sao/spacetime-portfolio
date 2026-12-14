import 'dart:ui';

import '../../content/content.dart';
import '../../space/system/body_look.dart';
import '../../space/system/system.dart';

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

/// By the look of the system's own body, because in a debug build two equal
/// constants of a look can be two objects.
final bodyRamps = <BodyLook, List<Ramp>>{
  bodies[SectionId.about]!.look: const [
    [
      Color(0xFF1A0F24),
      Color(0xFF47203A),
      Color(0xFF8C3F38),
      Color(0xFFCB7040),
      Color(0xFFF0AE66),
      Color(0xFFFFE6B0),
    ],
  ],
  bodies[SectionId.work]!.look: const [
    [
      Color(0xFF0D1030),
      Color(0xFF17315C),
      Color(0xFF1F6480),
      Color(0xFF34A096),
      Color(0xFF86D6B0),
      Color(0xFFE8F9D8),
    ],
  ],
  bodies[SectionId.personal]!.look: const [
    [
      Color(0xFF1C1230),
      Color(0xFF4A2C48),
      Color(0xFF8A5648),
      Color(0xFFC78E54),
      Color(0xFFEBC885),
      Color(0xFFFFF3CC),
    ],
  ],
  bodies[SectionId.contact]!.look: const [
    [
      Color(0xFF0B0F36),
      Color(0xFF1D3276),
      Color(0xFF2F66B4),
      Color(0xFF5FACDE),
      Color(0xFFBDE6F2),
      Color(0xFFFFFFFF),
    ],
  ],
};
