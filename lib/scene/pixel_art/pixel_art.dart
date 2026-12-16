import 'dart:math' as math;

import '../../space/rgb.dart';
import 'held_body_views.dart';
import 'palette.dart';
import 'ramps.dart';

/// The size of an art pixel, in logical pixels. The scene draws each of its
/// layers small, with one pixel for each art pixel, and grades each art pixel
/// to the tones of its object's ramps.
const artPixelSize = 4.0;

/// What the layers keep from frame to frame for the pixel art.
typedef AppliedPixelArt = ({
  HeldBodyViews heldBodyViews,
  double twinklesPerSecond,
});

/// How the art colors change a color before they find its tone in a ramp.
abstract final class ArtGrading {
  static const _contrast = 1.1;
  static const _saturation = 1.3;

  /// The color that the grading changes to [color].
  static Rgb undo(Rgb color) {
    final gray = 0.299 * color.red + 0.587 * color.green + 0.114 * color.blue;
    double undo(double channel) =>
        ((gray + (channel - gray) / _saturation) - 0.5) / _contrast + 0.5;
    return Rgb(undo(color.red), undo(color.green), undo(color.blue));
  }

  static Rgb _apply(Rgb color) {
    double grade(double channel) =>
        ((channel - 0.5) * _contrast + 0.5).clamp(0.0, 1.0);
    final red = grade(color.red);
    final green = grade(color.green);
    final blue = grade(color.blue);
    final gray = 0.299 * red + 0.587 * green + 0.114 * blue;
    double saturate(double channel) =>
        (gray + (channel - gray) * _saturation).clamp(0.0, 1.0);
    return Rgb(saturate(red), saturate(green), saturate(blue));
  }
}

/// The art color of each color, as RGBA bytes: the graded color goes to the
/// ramp with the nearest hue, and there to the tone with the nearest
/// lightness.
int Function(Rgb color) artColorsOf(List<Ramp> ramps) {
  final tones = [
    for (final ramp in ramps)
      [for (final color in ramp) PaletteColor(Rgb(color.r, color.g, color.b))],
  ];
  return (color) {
    final lab = ArtGrading._apply(color).okLab;
    ({PaletteColor darker, PaletteColor lighter, double share})? nearest;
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
          // Only a ramp that ends before this lightness has this error.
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
