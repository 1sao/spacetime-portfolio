import 'dart:math' as math;
import 'dart:ui';

import '../../space/rgb.dart';

/// The art colors of one material, from its shadow to its brightest light.
/// A layer shows only the art colors of its ramps: [artColorsOf] turns each
/// color that the layer's shader makes into one of them.
///
/// A tone is a place along a ramp, counted from its darkest art color: tone 2
/// is the third art color, and tone 2.5 is halfway from it to the fourth.
extension type const Ramp(List<Color> artColors) {
  /// The color at [tone], a blend of the two art colors around it.
  Rgb colorAt(double tone) {
    final darker = tone.floor().clamp(0, artColors.length - 2);
    final color = Color.lerp(
      artColors[darker],
      artColors[darker + 1],
      (tone - darker).clamp(0.0, 1.0),
    )!;
    return Rgb(color.r, color.g, color.b);
  }
}

/// The art color of each color, as RGBA bytes. The color, with
/// [PixelArtContrastAndSaturation.withPixelArtContrastAndSaturation], goes to
/// the ramp that is nearest to it at its lightness, and there to the art color
/// with the nearest lightness.
int Function(Rgb color) artColorsOf(List<Ramp> ramps) {
  final rampsToSearch = [
    for (final ramp in ramps)
      [
        for (final color in ramp.artColors)
          _ArtColor(Rgb(color.r, color.g, color.b)),
      ],
  ];
  return (color) {
    final lab = color.withPixelArtContrastAndSaturation.okLab;
    ({_ArtColor darker, _ArtColor lighter, double share})? nearest;
    var smallestError = double.infinity;
    for (final ramp in rampsToSearch) {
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

/// An art color, with its OKLab color to compare colors against.
class _ArtColor {
  _ArtColor(Rgb color) : bytes = color.toBytes(), okLab = color.okLab;

  final int bytes;
  final OkLab okLab;
}

const _contrast = 1.1;
const _saturation = 1.3;

extension PixelArtContrastAndSaturation on Rgb {
  Rgb get withPixelArtContrastAndSaturation {
    final contrasted = _eachChannel((channel) => channel.withPixelArtContrast);
    final luma = contrasted._luma;
    return contrasted._eachChannel(
      (channel) => channel.withPixelArtSaturation(luma),
    );
  }

  Rgb get withoutPixelArtContrastAndSaturation {
    final luma = _luma;
    return _eachChannel(
      (channel) =>
          channel.withoutPixelArtSaturation(luma).withoutPixelArtContrast,
    );
  }

  /// The brightness that the eye sees, with the weights of Rec. 601.
  double get _luma => 0.299 * red + 0.587 * green + 0.114 * blue;

  Rgb _eachChannel(double Function(double channel) change) =>
      Rgb(change(red), change(green), change(blue));
}

extension on double {
  double get withPixelArtContrast =>
      ((this - 0.5) * _contrast + 0.5).clamp(0.0, 1.0);

  double get withoutPixelArtContrast => (this - 0.5) / _contrast + 0.5;

  double withPixelArtSaturation(double luma) =>
      (luma + (this - luma) * _saturation).clamp(0.0, 1.0);

  double withoutPixelArtSaturation(double luma) =>
      luma + (this - luma) / _saturation;
}

typedef OkLab = (double lightness, double greenRed, double blueYellow);

extension RgbAsBytesAndOkLab on Rgb {
  /// As [PixelFormat.rgba8888] stores a pixel: red is the lowest byte.
  int toBytes() {
    int byte(double channel) => (channel.clamp(0.0, 1.0) * 255).round();
    return 0xFF000000 | byte(blue) << 16 | byte(green) << 8 | byte(red);
  }

  OkLab get okLab {
    // 2.2 is close enough to sRGB's curve to compare colors.
    double linear(double channel) => math.pow(channel, 2.2).toDouble();
    double cubeRoot(double value) => math.pow(value, 1 / 3).toDouble();
    final red = linear(this.red);
    final green = linear(this.green);
    final blue = linear(this.blue);
    final l = cubeRoot(
      0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue,
    );
    final m = cubeRoot(
      0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue,
    );
    final s = cubeRoot(
      0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue,
    );
    return (
      0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
      1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
      0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
    );
  }
}
