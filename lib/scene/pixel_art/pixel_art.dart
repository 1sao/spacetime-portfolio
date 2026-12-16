import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/rgb.dart';
import 'palette.dart';
import 'ramps.dart';
import 'sky_palette.dart';

/// Null draws the scene as it is. The `pixels` value of the URL's query, such
/// as `?pixels=console`, sets the first one.
final pixelArtProvider = NotifierProvider<PixelArtNotifier, PixelArt?>(
  PixelArtNotifier.new,
);

class PixelArtNotifier extends Notifier<PixelArt?> {
  @override
  PixelArt? build() {
    final query = Uri.base.queryParameters;
    final style = PixelArtStyle.values.asNameMap()[query['pixels']];
    if (style == null) return null;
    double? number(String name) => double.tryParse(query[name] ?? '');
    return style.look.copyWith(
      pixelSize: number('pixelSize'),
      contrast: number('contrast'),
      gamma: number('gamma'),
      nebulaBrightness: number('nebula'),
      skyColorfulness: number('skyColorfulness'),
      landingZoom: number('landingZoom'),
      skyPalette: SkyPalette.values.asNameMap()[query['palette']],
      effects: query['effects']
          ?.split(',')
          .map((name) => PixelArtEffect.values.asNameMap()[name])
          .nonNulls
          .toSet(),
    );
  }

  // ignore: use_setters_to_change_properties, reads better in a callback.
  void show(PixelArt? pixelArt) => state = pixelArt;
}

/// How the scene turns into pixel art: each of its layers is drawn small, and
/// each art pixel is graded to a few colors.
@immutable
class PixelArt {
  const PixelArt({
    required this.pixelSize,
    this.colors = const AllColors(),
    this.contrast = 1,
    this.saturation = 1,
    this.gamma = 1,
    this.effects = const {},
    this.nebulaBrightness = 1,
    this.skyColorfulness = 1,
    this.landingZoom = 1,
    this.skyPalette = SkyPalette.mauve,
  });

  /// The size of an art pixel, in logical pixels.
  final double pixelSize;

  final PixelArtColors colors;
  final double contrast;
  final double saturation;

  /// Under 1 makes the dark parts brighter.
  final double gamma;

  final Set<PixelArtEffect> effects;

  /// Of the clouds under [PixelArtEffect.stars]. 0 is a black sky.
  final double nebulaBrightness;

  /// How far apart the hues of the sky's clouds are. At 0, they are all of one
  /// blue. At 1, they go from teal over violet to plum.
  final double skyColorfulness;

  /// How much larger the Landing shows the system than the sharp scene does.
  final double landingZoom;

  final SkyPalette skyPalette;

  /// Whether a crossfade is a dissolve, with art pixels of one size.
  bool get hasDissolve =>
      effects.contains(PixelArtEffect.dissolve) && colors is! AllColors;

  PixelArtLook get look => (
    hasOwnPalettes: effects.contains(PixelArtEffect.palettes),
    colors: colors,
    skyColorfulness: skyColorfulness,
    skyPalette: skyPalette,
    contrast: contrast,
    saturation: saturation,
    gamma: gamma,
  );

  PixelArt copyWith({
    double? pixelSize,
    double? contrast,
    double? gamma,
    Set<PixelArtEffect>? effects,
    double? nebulaBrightness,
    double? skyColorfulness,
    double? landingZoom,
    SkyPalette? skyPalette,
  }) => PixelArt(
    pixelSize: pixelSize ?? this.pixelSize,
    colors: colors,
    contrast: contrast ?? this.contrast,
    saturation: saturation,
    gamma: gamma ?? this.gamma,
    effects: effects ?? this.effects,
    nebulaBrightness: nebulaBrightness ?? this.nebulaBrightness,
    skyColorfulness: skyColorfulness ?? this.skyColorfulness,
    landingZoom: landingZoom ?? this.landingZoom,
    skyPalette: skyPalette ?? this.skyPalette,
  );
}

/// What makes the scene look drawn, and not scaled down.
enum PixelArtEffect {
  /// The scene and each body have a few colors of their own.
  palettes,

  /// The planets and the disk have large plain shapes, without fine texture. A
  /// gas giant's gas swirls in shapes twice as large as the sharp scene's.
  shapes,

  /// The stars are small drawn shapes over clouds of a few colors. The stars
  /// and the clouds lie on a panorama, a picture of all directions, which
  /// slides as one when the camera turns. So no star moves against the others.
  stars,

  /// With [stars], each star is brighter or dimmer for a moment at times.
  twinkling,

  /// With [stars], the stars gather where the sharp scene's sky has more of
  /// them, and leave other parts of the sky nearly empty.
  starDensity,

  /// A planet's glow has a few steps.
  glow,

  /// On the Landing, the hole and each body keep the same pixels as the camera
  /// moves them, and move by whole art pixels. Everywhere, the stars keep
  /// their pixels as the camera turns.
  snapping,

  /// With [snapping], they move smoothly between the art pixels, each on its
  /// own grid.
  gliding,

  /// With [snapping], a planet keeps its pixels until it looks different by
  /// about an art pixel.
  holding,

  /// In its section, a planet is nearer, so it has more art pixels.
  closeUp,

  /// In a crossfade, the old frame goes away pixel by pixel.
  dissolve,

  /// The planets' titles have letters and leaders of squares.
  labels,
}

/// What turns a color into its art color.
typedef PixelArtLook = ({
  /// Whether the scene and each body have palettes of their own.
  bool hasOwnPalettes,
  PixelArtColors colors,
  double skyColorfulness,
  SkyPalette skyPalette,
  double contrast,
  double saturation,
  double gamma,
});

extension LookMatcher on PixelArtLook {
  /// The color that [contrast] and [saturation] change to [color].
  Rgb beforeGrading(Rgb color) {
    final gray = 0.299 * color.red + 0.587 * color.green + 0.114 * color.blue;
    double undo(double channel) =>
        ((gray + (channel - gray) / saturation) - 0.5) / contrast + 0.5;
    return Rgb(undo(color.red), undo(color.green), undo(color.blue));
  }

  /// The art color of a color, as RGBA bytes.
  int Function(Rgb color) get matcher {
    final match = colors.matcher();
    double grade(double channel) =>
        ((math.pow(channel, gamma) - 0.5) * contrast + 0.5).clamp(0.0, 1.0);
    return (color) {
      final red = grade(color.red);
      final green = grade(color.green);
      final blue = grade(color.blue);
      final gray = 0.299 * red + 0.587 * green + 0.114 * blue;
      double saturate(double channel) =>
          (gray + (channel - gray) * saturation).clamp(0.0, 1.0);
      return match(Rgb(saturate(red), saturate(green), saturate(blue)));
    };
  }
}

sealed class PixelArtColors {
  const PixelArtColors();

  /// The art color of a color, as RGBA bytes.
  int Function(Rgb color) matcher();
}

class AllColors extends PixelArtColors {
  const AllColors();

  @override
  int Function(Rgb color) matcher() =>
      (color) => color.toBytes();
}

/// Each channel has [count] steps.
class ChannelLevels extends PixelArtColors {
  const ChannelLevels(this.count);

  final int count;

  @override
  int Function(Rgb color) matcher() {
    final steps = count - 1;
    // The square root makes the dark steps smaller, so the dark sky has more
    // of them.
    double level(double channel) {
      final level = math.min(
        (math.sqrt(channel) * steps + 0.5).floor() / steps,
        1.0,
      );
      return level * level;
    }

    return (color) =>
        Rgb(level(color.red), level(color.green), level(color.blue)).toBytes();
  }
}

/// The lightness has [count] steps, and the hues stay as they are.
class LightnessLevels extends PixelArtColors {
  const LightnessLevels(this.count);

  final int count;

  @override
  int Function(Rgb color) matcher() {
    final steps = count - 1;
    return (color) {
      final lightness = math.max(color.okLab.$1, 1e-3);
      final level = (lightness * steps + 0.5).floor() / steps;
      // Light k^3 times as strong is k times as light in OKLab, with the
      // same hue.
      final gain = math.pow(level / lightness, 3 / 2.2).toDouble();
      return Rgb(
        color.red * gain,
        color.green * gain,
        color.blue * gain,
      ).toBytes();
    };
  }
}

class PaletteColors extends PixelArtColors {
  const PaletteColors(this.palette);

  final List<Color> palette;

  /// The color of the palette that comes nearest to a color.
  @override
  int Function(Rgb color) matcher() {
    final palette = [
      for (final color in this.palette)
        PaletteColor(Rgb(color.r, color.g, color.b)),
    ];
    return (color) => palette.nearestTo(color.okLab).bytes;
  }
}

/// Each color goes to the ramp with the nearest hue, and there to the tone with
/// the nearest lightness.
class RampColors extends PixelArtColors {
  const RampColors(this.ramps, {this.firstRampError = 1});

  final List<Ramp> ramps;

  /// How much an error counts in the first ramp. Below 1, colors without much
  /// hue go there.
  final double firstRampError;

  @override
  int Function(Rgb color) matcher() {
    final ramps = [
      for (final ramp in this.ramps)
        [
          for (final color in ramp)
            PaletteColor(Rgb(color.r, color.g, color.b)),
        ],
    ];
    return (color) {
      final lab = color.okLab;
      ({PaletteColor darker, PaletteColor lighter, double share})? nearest;
      var smallestError = double.infinity;
      for (final (rampIndex, ramp) in ramps.indexed) {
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
        final preference = rampIndex == 0 ? firstRampError : 1.0;
        final lightness =
            darker.okLab.$1 + (lighter.okLab.$1 - darker.okLab.$1) * share;
        final error =
            preference *
                (math.pow(lab.$2 - greenRed, 2) +
                    math.pow(lab.$3 - blueYellow, 2)) +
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
}

/// The size of an art pixel of [PixelArtStyle.sprite], in logical pixels.
/// `?pixelSize=` and the debug menu change it.
const spritePixelSize = 4.0;

/// The looks to compare.
enum PixelArtStyle {
  /// Large pixels and nothing else, to show what the other steps add.
  raw(PixelArt(pixelSize: 4)),

  /// Small pixels, with flat bands of color.
  crisp(
    PixelArt(
      pixelSize: 3,
      colors: LightnessLevels(14),
      contrast: 1.05,
      saturation: 1.15,
    ),
  ),

  /// A 16-bit console: a few steps of each channel.
  console(
    PixelArt(
      pixelSize: 3,
      colors: ChannelLevels(8),
      contrast: 1.08,
      saturation: 1.2,
    ),
  ),

  /// The site's own colors, and a few blues for the sky and the planets.
  spacetime(
    PixelArt(
      pixelSize: 3,
      colors: PaletteColors(spacetimePalette),
      saturation: 1.1,
    ),
  ),

  /// One amber tube: six tones.
  amber(
    PixelArt(pixelSize: 3, colors: PaletteColors(amberPalette), gamma: 1.15),
  ),

  /// Drawn, not scaled down: each object has plain shapes and its own ramp of
  /// colors, with hard edges between its tones.
  sprite(
    PixelArt(
      pixelSize: spritePixelSize,
      colors: LightnessLevels(14),
      skyColorfulness: 1,
      landingZoom: 1.12,
      contrast: 1.1,
      saturation: 1.3,
      effects: {
        PixelArtEffect.palettes,
        PixelArtEffect.shapes,
        PixelArtEffect.stars,
        PixelArtEffect.twinkling,
        PixelArtEffect.glow,
        PixelArtEffect.snapping,
        PixelArtEffect.gliding,
        PixelArtEffect.holding,
        PixelArtEffect.closeUp,
        PixelArtEffect.dissolve,
        PixelArtEffect.labels,
      },
    ),
  );

  const PixelArtStyle(this.look);

  final PixelArt look;
}
