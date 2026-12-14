import 'dart:ui';

import '../../content/content.dart';
import '../../space/rgb.dart';
import '../../space/system/body_look.dart';
import '../../space/system/system.dart';
import '../../space/system/turbulence.dart';
import 'ramps.dart';

/// A body as a drawing. Its materials (sea, land, cloud) have hues that are far
/// apart, and each has a ramp, so that they still differ where the light is
/// the same.
class DrawnBody {
  const DrawnBody({required this.look, required this.ramps});

  final BodyLook look;
  final List<Ramp> ramps;
}

/// By the look of the system's own body, because in a debug build two equal
/// constants of a look can be two objects.
final drawnBodies = <BodyLook, DrawnBody>{
  bodies[SectionId.about]!.look: const DrawnBody(
    look: KeplerLook(
      air: Rgb(0.24, 0.083, 0.24),
      greenLand: Rgb(4, 1.6, 0.36),
      dryLand: Rgb(2.8, 1.7, 0.6),
      polarIce: Rgb(4, 3.4, 3),
      clouds: Rgb(0.5, 0.32, 0.2),
      seaLevel: 0.1,
      dryness: 3,
      glint: Rgb(3, 1.2, 0.3),
      oceanReflection: Rgb(0.026, 0.021, 0.01),
      glare: Rgb(3060, 1200, 300),
      seed: (2.6, 0.21),
    ),
    ramps: [
      [
        Color(0xFF1A0F24),
        Color(0xFF4A1F33),
        Color(0xFF8F3A30),
        Color(0xFFCF6A38),
        Color(0xFFF2A85C),
        Color(0xFFFFE6B0),
      ],
      [
        Color(0xFF160E26),
        Color(0xFF33204A),
        Color(0xFF5C3B66),
        Color(0xFF8F6280),
        Color(0xFFC79C98),
        Color(0xFFFFE6D0),
      ],
    ],
  ),
  bodies[SectionId.work]!.look: const DrawnBody(
    look: RingedLook(
      base: Rgb(0.1, 0.36, 0.66),
      wideBand: Rgb(0.1, 0.6, 0.4),
      thinBand: Rgb(1, 0.86, 0.58),
      darkBand: Rgb(0.1, 0.12, 0.46),
      bandFrequencies: (3, 2, 3, 2),
      rim: Rgb(-1, -1.2, -1),
      absorption: Rgb(0.45, 0.25, 0.15),
      ringLayout: (0, 0, 0, 0),
      turbulence: Turbulence(
        flow: GasFlow.streaks,
        maxBandShift: 0.17,
        contrast: 1.3,
        maxFlowLength: 0.8,
        flowCyclesPerTurn: 5,
      ),
    ),
    ramps: [
      [
        Color(0xFF0D1030),
        Color(0xFF16305F),
        Color(0xFF1C5C8C),
        Color(0xFF2E93B4),
        Color(0xFF7ED0D2),
        Color(0xFFE8F9D8),
      ],
      [
        Color(0xFF0D1030),
        Color(0xFF103C4A),
        Color(0xFF1A6A56),
        Color(0xFF3FA066),
        Color(0xFF9BD684),
        Color(0xFFF2F9C8),
      ],
      [
        Color(0xFF1B1636),
        Color(0xFF4C4056),
        Color(0xFF8C7468),
        Color(0xFFCBAE80),
        Color(0xFFF2DEA8),
        Color(0xFFFFF8DC),
      ],
    ],
  ),
  bodies[SectionId.personal]!.look: const DrawnBody(
    look: RingedLook(
      base: Rgb(0.86, 0.66, 0.36),
      wideBand: Rgb(0.8, 0.36, 0.16),
      thinBand: Rgb(0.95, 0.92, 0.86),
      darkBand: Rgb(0.44, 0.16, 0.14),
      bandFrequencies: (5, 3, 7, 2),
      rim: Rgb(-1.4, -1.4, -1),
      absorption: Rgb(0.15, 0.3, 0.5),
      ringColor: Rgb(0.95, 0.8, 0.55),
      ringStripeColor: Rgb(0.7, 0.5, 0.36),
      // Two rings with a gap, and ripples wide enough for an art pixel.
      ringLayout: (2, 0.4, 0, 0.32),
      ringFrequencies: (1.4, 0, 0, 0.6),
      ringOpacity: 1.7,
      turbulence: Turbulence(
        flow: GasFlow.vortices,
        maxBandShift: 0.4,
        contrast: 1.3,
        maxFlowLength: 0.8,
        flowCyclesPerTurn: 5,
      ),
    ),
    ramps: [
      [
        Color(0xFF1C1230),
        Color(0xFF4A2C48),
        Color(0xFF8A5648),
        Color(0xFFC78E54),
        Color(0xFFEBC885),
        Color(0xFFFFF3CC),
      ],
      [
        Color(0xFF1C1230),
        Color(0xFF501E36),
        Color(0xFF923430),
        Color(0xFFCB6236),
        Color(0xFFF09E58),
        Color(0xFFFFE0A8),
      ],
      [
        Color(0xFF221A3A),
        Color(0xFF55496A),
        Color(0xFF94868E),
        Color(0xFFCCC0B4),
        Color(0xFFF2EAD8),
        Color(0xFFFFFFFF),
      ],
    ],
  ),
  bodies[SectionId.contact]!.look: const DrawnBody(
    look: KeplerLook(
      air: Rgb(0.02, 0.12, 0.36),
      greenLand: Rgb(0.7, 1.5, 0.9),
      dryLand: Rgb(0.9, 1.3, 0.8),
      polarIce: Rgb(3.1, 3.35, 3.6),
      clouds: Rgb(6, 6.2, 6.4),
      seaLevel: 0.125,
      dryness: 1,
      glint: Rgb(2, 2.5, 3),
      oceanReflection: Rgb(0.13, 0.104, 0.05),
      glare: Rgb(1500, 2000, 3060),
      seed: (0.5, 0),
    ),
    ramps: [
      [
        Color(0xFF0B0F36),
        Color(0xFF1B2F78),
        Color(0xFF2A62B6),
        Color(0xFF55A6E0),
        Color(0xFFB4E2F4),
        Color(0xFFFFFFFF),
      ],
      [
        Color(0xFF1A2046),
        Color(0xFF465480),
        Color(0xFF8696B6),
        Color(0xFFC0D0DE),
        Color(0xFFEDF6FA),
        Color(0xFFFFFFFF),
      ],
      [
        Color(0xFF0E2040),
        Color(0xFF285060),
        Color(0xFF4E8A7C),
        Color(0xFF90C49E),
        Color(0xFFD4EEC4),
        Color(0xFFFFFFFF),
      ],
    ],
  ),
};
