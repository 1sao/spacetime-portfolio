import 'dart:math' as math;

import '../../space/rgb.dart';
import 'ramps.dart';
import 'tone.dart';

/// The size of an art pixel, in logical pixels.
const artPixelSize = 4.0;

const _contrast = 1.1;
const _saturation = 1.3;

/// The color that grades to [color]. Its art color is the tone nearest to
/// [color].
Rgb ungraded(Rgb color) {
  final gray = color.gray;
  double ungrade(double channel) =>
      ((gray + (channel - gray) / _saturation) - 0.5) / _contrast + 0.5;
  return Rgb(ungrade(color.red), ungrade(color.green), ungrade(color.blue));
}

/// Raises the contrast and the saturation of [color] before the art colors
/// pick its tone.
Rgb _graded(Rgb color) {
  double grade(double channel) =>
      ((channel - 0.5) * _contrast + 0.5).clamp(0.0, 1.0);
  final contrasted = Rgb(
    grade(color.red),
    grade(color.green),
    grade(color.blue),
  );
  final gray = contrasted.gray;
  double saturate(double channel) =>
      (gray + (channel - gray) * _saturation).clamp(0.0, 1.0);
  return Rgb(
    saturate(contrasted.red),
    saturate(contrasted.green),
    saturate(contrasted.blue),
  );
}

extension on Rgb {
  double get gray => 0.299 * red + 0.587 * green + 0.114 * blue;
}

/// The art color of each color, as RGBA bytes. The graded color goes to the
/// ramp that is nearest to it at its lightness, and there to the tone with
/// the nearest lightness.
int Function(Rgb color) artColorsOf(List<Ramp> ramps) {
  final tones = [
    for (final ramp in ramps)
      [for (final color in ramp) Tone(Rgb(color.r, color.g, color.b))],
  ];
  return (color) {
    final lab = _graded(color).okLab;
    ({Tone darker, Tone lighter, double share})? nearest;
    var smallestError = double.infinity;
    for (final ramp in tones) {
      var index = 0;
      while (index < ramp.length - 2 && ramp[index + 1].okLab.$1 <= lab.$1) {
        index++;
      }
      final (darker, lighter) = (ramp[index], ramp[index + 1]);
      final range = lighter.okLab.$1 - darker.okLab.$1;
      final share = ((lab.$1 - darker.okLab.$1) / range).clamp(0.0, 1.0);
      final greenRed =
          darker.okLab.$2 + (lighter.okLab.$2 - darker.okLab.$2) * share;
      final blueYellow =
          darker.okLab.$3 + (lighter.okLab.$3 - darker.okLab.$3) * share;
      final lightness =
          darker.okLab.$1 + (lighter.okLab.$1 - darker.okLab.$1) * share;
      final error =
          math.pow(lab.$2 - greenRed, 2) +
          math.pow(lab.$3 - blueYellow, 2) +
          // Lightness counts only past either end of a ramp: inside it, the
          // share matches the lightness.
          math.pow(lab.$1 - lightness, 2);
      if (error < smallestError) {
        smallestError = error.toDouble();
        nearest = (darker: darker, lighter: lighter, share: share);
      }
    }
    final (:darker, :lighter, :share) = nearest!;
    return (share > 0.5 ? lighter : darker).bytes;
  };
}
