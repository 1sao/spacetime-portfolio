import 'dart:math' as math;
import 'dart:ui';

import '../../space/rgb.dart';

typedef OkLab = (double lightness, double greenRed, double blueYellow);

/// A tone of a ramp, with what the art colors compare.
class PaletteColor {
  PaletteColor(Rgb color) : bytes = color.toBytes(), okLab = color.okLab;

  final int bytes;
  final OkLab okLab;
}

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
