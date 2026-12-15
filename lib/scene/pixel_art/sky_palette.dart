import 'dart:ui';

import 'sky_style.dart';

/// The colors of the clouds of [SkyStyle.puffs], from the darkest sky to the
/// lit side of the lightest puffs. Each has five tones in about even steps of
/// lightness, and its hue turns as it gets lighter, as a pixel artist's ramp
/// does.
enum SkyPalette {
  /// Muted purples.
  mauve([
    Color(0xFF120A1C),
    Color(0xFF2A1A36),
    Color(0xFF452A55),
    Color(0xFF6A4174),
    Color(0xFF956394),
  ], diskRampError: 1),

  /// From navy over violet to rose, as the sky after sunset.
  dusk([
    Color(0xFF0E0A1E),
    Color(0xFF221A40),
    Color(0xFF422760),
    Color(0xFF73366E),
    Color(0xFFB25878),
  ], diskRampError: 1),

  /// From deep blue to sea green, which sets off the orange disk.
  teal([
    Color(0xFF08121A),
    Color(0xFF0F2A33),
    Color(0xFF17454C),
    Color(0xFF276B68),
    Color(0xFF4E9A86),
  ], diskRampError: 1),

  /// Blues that turn a little violet as they get lighter.
  indigo([
    Color(0xFF0A0C1E),
    Color(0xFF151B3E),
    Color(0xFF232E62),
    Color(0xFF3A4B8E),
    Color(0xFF6E74C0),
  ], diskRampError: 1),

  /// Cold blue grays that turn to a pale cyan.
  ice([
    Color(0xFF0A0F1A),
    Color(0xFF172437),
    Color(0xFF263D57),
    Color(0xFF3F6380),
    Color(0xFF7397B0),
  ], diskRampError: 1),

  /// From a dark wine to a dusty rose, close to the disk's own hues.
  rose([
    Color(0xFF150A14),
    Color(0xFF301426),
    Color(0xFF4E1F3A),
    Color(0xFF7A3050),
    Color(0xFFAE5068),
  ], diskRampError: 1),

  /// From a dark green to olive.
  moss([
    Color(0xFF0A120F),
    Color(0xFF15261E),
    Color(0xFF22402E),
    Color(0xFF3A6340),
    Color(0xFF6A8E52),
  ], diskRampError: 1),

  /// From a dark brown to gold, as dust lit by a warm star. Its hues are near
  /// the disk's, so the disk's gas keeps its own ramp only by preference.
  amber([
    Color(0xFF130C0C),
    Color(0xFF2C1A14),
    Color(0xFF4A2C1A),
    Color(0xFF704420),
    Color(0xFFA06C2A),
  ], diskRampError: 0.3),

  /// Grays with a little blue, so that only the hole and the stars have hues.
  slate([
    Color(0xFF0E0E14),
    Color(0xFF1E1E28),
    Color(0xFF323240),
    Color(0xFF4C4C5E),
    Color(0xFF727286),
  ], diskRampError: 1);

  const SkyPalette(this.colors, {required this.diskRampError});

  final List<Color> colors;

  /// How much the hue error of a color counts toward the disk's ramp, from 0
  /// to 1. Below 1, the disk's gas goes to its own ramp although a sky tone has
  /// a nearer hue. Too low a value gives the seams between sky tones the disk's
  /// colors.
  final double diskRampError;
}
