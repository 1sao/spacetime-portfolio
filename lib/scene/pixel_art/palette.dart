import 'dart:math' as math;
import 'dart:ui';

import '../../space/rgb.dart';

const spacetimePalette = [
  Color(0xFF05060A),
  Color(0xFF100E10),
  Color(0xFF1C1817),
  Color(0xFF2B2422),
  Color(0xFF3B3436),
  Color(0xFF5A5054),
  Color(0xFF857A7C),
  Color(0xFFB9ADA8),
  Color(0xFFE4DACB),
  Color(0xFFFFFFFF),
  Color(0xFF2E1A12),
  Color(0xFF4F2C1A),
  Color(0xFF7E4A28),
  Color(0xFFBE8448),
  Color(0xFFF2A54C),
  Color(0xFFF9D896),
  Color(0xFF121A30),
  Color(0xFF26365E),
  Color(0xFF47659A),
  Color(0xFF8FB0D0),
  Color(0xFF1D4450),
  Color(0xFF4A8A92),
  Color(0xFF6B2A26),
  Color(0xFFD0553C),
];

const amberPalette = [
  Color(0xFF05060A),
  Color(0xFF1C120B),
  Color(0xFF4A2B14),
  Color(0xFFA8662B),
  Color(0xFFF2A54C),
  Color(0xFFF4EAD4),
];

typedef OkLab = (double lightness, double greenRed, double blueYellow);

class PaletteColor {
  PaletteColor(Rgb color) : bytes = color.toBytes(), okLab = color.okLab;

  final int bytes;
  final OkLab okLab;
}

extension NearestPaletteColor on List<PaletteColor> {
  PaletteColor nearestTo(OkLab lab) {
    var nearest = first;
    var smallestError = double.infinity;
    for (final candidate in this) {
      final difference = candidate.okLab - lab;
      final error = difference.dot(difference);
      if (error < smallestError) {
        smallestError = error;
        nearest = candidate;
      }
    }
    return nearest;
  }
}

extension OkLabVector on OkLab {
  OkLab operator +(OkLab other) =>
      ($1 + other.$1, $2 + other.$2, $3 + other.$3);

  OkLab operator -(OkLab other) =>
      ($1 - other.$1, $2 - other.$2, $3 - other.$3);

  double dot(OkLab other) => $1 * other.$1 + $2 * other.$2 + $3 * other.$3;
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
