import 'dart:ui';

import '../../content/content.dart';
import '../../space/system/body_look.dart';
import '../../space/system/system.dart';
import 'ramp.dart';

/// The ramps of each body's art colors, one for each of its materials, such
/// as sea and land, or gas and rings. The materials' hues are far apart, so
/// that they still differ where the light is the same.
///
/// Keyed by the look of each body in [bodies], not by a new constant: the map
/// compares looks by identity, and in a debug build two equal constant looks
/// can be two objects.
final bodyRamps = <BodyLook, List<Ramp>>{
  bodies[SectionId.about]!.look: const [
    Ramp([
      Color(0xFF1E1418),
      Color(0xFF3F2A26),
      Color(0xFF6E4A38),
      Color(0xFFA0724E),
      Color(0xFFCFA16E),
      Color(0xFFF2D6A4),
    ]),
    Ramp([
      Color(0xFF1A1620),
      Color(0xFF3A3238),
      Color(0xFF625650),
      Color(0xFF8E8274),
      Color(0xFFBDB2A0),
      Color(0xFFEEE6D4),
    ]),
  ],
  bodies[SectionId.work]!.look: const [
    Ramp([
      Color(0xFF0D1030),
      Color(0xFF16305F),
      Color(0xFF1C5C8C),
      Color(0xFF2E93B4),
      Color(0xFF7ED0D2),
      Color(0xFFE8F9D8),
    ]),
    Ramp([
      Color(0xFF0D1030),
      Color(0xFF103C4A),
      Color(0xFF1A6A56),
      Color(0xFF3FA066),
      Color(0xFF9BD684),
      Color(0xFFF2F9C8),
    ]),
    Ramp([
      Color(0xFF1B1636),
      Color(0xFF4C4056),
      Color(0xFF8C7468),
      Color(0xFFCBAE80),
      Color(0xFFF2DEA8),
      Color(0xFFFFF8DC),
    ]),
  ],
  bodies[SectionId.personal]!.look: const [
    Ramp([
      Color(0xFF1C1230),
      Color(0xFF4A2C48),
      Color(0xFF8A5648),
      Color(0xFFC78E54),
      Color(0xFFEBC885),
      Color(0xFFFFF3CC),
    ]),
    Ramp([
      Color(0xFF1C1230),
      Color(0xFF501E36),
      Color(0xFF923430),
      Color(0xFFCB6236),
      Color(0xFFF09E58),
      Color(0xFFFFE0A8),
    ]),
    Ramp([
      Color(0xFF221A3A),
      Color(0xFF55496A),
      Color(0xFF94868E),
      Color(0xFFCCC0B4),
      Color(0xFFF2EAD8),
      Color(0xFFFFFFFF),
    ]),
  ],
  bodies[SectionId.contact]!.look: const [
    Ramp([
      Color(0xFF0B0F36),
      Color(0xFF1B2F78),
      Color(0xFF2A62B6),
      Color(0xFF55A6E0),
      Color(0xFFB4E2F4),
      Color(0xFFFFFFFF),
    ]),
    Ramp([
      Color(0xFF1A2046),
      Color(0xFF465480),
      Color(0xFF8696B6),
      Color(0xFFC0D0DE),
      Color(0xFFEDF6FA),
      Color(0xFFFFFFFF),
    ]),
    Ramp([
      Color(0xFF0E2040),
      Color(0xFF285060),
      Color(0xFF4E8A7C),
      Color(0xFF90C49E),
      Color(0xFFD4EEC4),
      Color(0xFFFFFFFF),
    ]),
  ],
};
