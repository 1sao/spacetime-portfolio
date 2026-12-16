import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/rgb.dart';
import 'gas_style.dart';
import 'palette.dart';
import 'ramps.dart';
import 'reading_stillness.dart';
import 'sky_palette.dart';
import 'sky_style.dart';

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
      method: PixelArtMethod.values.asNameMap()[query['method']],
      place: PixelArtPlace.values.asNameMap()[query['place']],
      pixelSize: number('pixelSize'),
      framesPerSecond: number('fps'),
      animationStepsPerSecond: number('steps'),
      twinklesPerSecond: number('twinkles'),
      readingTwinklesPerSecond: number('readingTwinkles'),
      sharpness: number('sharpness'),
      contrast: number('contrast'),
      gamma: number('gamma'),
      nebulaBrightness: number('nebula'),
      skyColorfulness: number('skyColorfulness'),
      ditherStrength: number('ditherStrength'),
      dither: Dither.values.asNameMap()[query['dither']],
      upscaling: Upscaling.values.asNameMap()[query['upscaling']],
      gasStyle: GasStyle.values.asNameMap()[query['gas']],
      landingZoom: number('landingZoom'),
      skyStyle: SkyStyle.values.asNameMap()[query['sky']],
      skyPalette: SkyPalette.values.asNameMap()[query['palette']],
      readingMotion: ReadingMotion.values.asNameMap()[query['reading']],
      starDrawing: StarDrawing.values.asNameMap()[query['stars']],
      skyProjection: SkyProjection.values.asNameMap()[query['projection']],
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

/// How the scene turns into pixel art: it is drawn small, then each art pixel
/// is graded, and dithered to a few colors.
@immutable
class PixelArt {
  const PixelArt({
    required this.pixelSize,
    this.place = PixelArtPlace.everywhere,
    this.method = PixelArtMethod.layers,
    this.samples = 2,
    this.colors = const AllColors(),
    this.dither = Dither.none,
    this.ditherStrength = 1,
    this.sharpness = 0,
    this.contrast = 1,
    this.saturation = 1,
    this.gamma = 1,
    this.framesPerSecond = 60,
    this.animationStepsPerSecond = 8,
    this.twinklesPerSecond = 6,
    this.readingTwinklesPerSecond = 6,
    this.effects = const {},
    this.upscaling = Upscaling.nearest,
    this.nebulaBrightness = 1,
    this.skyColorfulness = 1,
    this.gasStyle = GasStyle.flow,
    this.landingZoom = 1,
    this.skyStyle = SkyStyle.nest,
    this.skyPalette = SkyPalette.mauve,
    this.readingMotion = ReadingMotion.full,
    this.starDrawing = StarDrawing.squares,
    this.skyProjection = SkyProjection.perspective,
  });

  /// The size of an art pixel, in logical pixels.
  final double pixelSize;

  final PixelArtPlace place;
  final PixelArtMethod method;

  /// The drawn pixels across one art pixel, 1 or 2. With 2, an art pixel is the
  /// average of four, so small stars and planets flicker less as they move.
  /// Only for [PixelArtMethod.image].
  final int samples;

  final PixelArtColors colors;
  final Dither dither;

  /// 0 is no dither, 1 is all of it.
  final double ditherStrength;

  /// How much an art pixel moves away from the average of the four around it.
  /// Only [PixelArtMethod.image] sharpens.
  final double sharpness;

  final double contrast;
  final double saturation;

  /// Under 1 makes the dark parts brighter.
  final double gamma;

  /// The most often that the scene is drawn again. The page always scrolls at
  /// the full rate. Only for [PixelArtMethod.image].
  final double framesPerSecond;

  /// How often the planets and the disk turn on to their next step, with
  /// [PixelArtEffect.stepping].
  final double animationStepsPerSecond;

  /// How often the stars change, with [PixelArtEffect.twinkling].
  final double twinklesPerSecond;

  /// The same while the scene holds still for reading, with
  /// [ReadingMotion.held].
  final double readingTwinklesPerSecond;

  final Set<PixelArtEffect> effects;
  final Upscaling upscaling;

  /// Of the clouds under [PixelArtEffect.stars]. 0 is a black sky.
  final double nebulaBrightness;

  /// How far apart the hues of the sky's clouds are. At 0, they are all of one
  /// blue. At 1, they go from teal over violet to plum.
  final double skyColorfulness;

  /// Only with [PixelArtEffect.shapes].
  final GasStyle gasStyle;

  /// How much larger the Landing shows the system than the sharp scene does.
  final double landingZoom;

  final SkyStyle skyStyle;

  /// Only with [SkyStyle.puffs].
  final SkyPalette skyPalette;

  final ReadingMotion readingMotion;

  /// Only with [PixelArtEffect.stars].
  final StarDrawing starDrawing;

  final SkyProjection skyProjection;

  /// Whether a crossfade is a dissolve, with art pixels of one size. Where only
  /// a part of the page is pixel art, they still grow.
  bool get hasDissolve =>
      effects.contains(PixelArtEffect.dissolve) &&
      place == PixelArtPlace.everywhere &&
      method == PixelArtMethod.layers &&
      colors is! AllColors;

  PixelArtLook get look => (
    hasOwnPalettes: effects.contains(PixelArtEffect.palettes),
    colors: colors,
    skyColorfulness: skyColorfulness,
    skyStyle: skyStyle,
    skyPalette: skyPalette,
    dither: dither,
    ditherStrength: ditherStrength,
    contrast: contrast,
    saturation: saturation,
    gamma: gamma,
  );

  PixelArt copyWith({
    double? pixelSize,
    PixelArtPlace? place,
    PixelArtMethod? method,
    Dither? dither,
    double? ditherStrength,
    double? sharpness,
    double? contrast,
    double? gamma,
    double? framesPerSecond,
    double? animationStepsPerSecond,
    double? twinklesPerSecond,
    double? readingTwinklesPerSecond,
    Set<PixelArtEffect>? effects,
    Upscaling? upscaling,
    double? nebulaBrightness,
    double? skyColorfulness,
    GasStyle? gasStyle,
    double? landingZoom,
    SkyStyle? skyStyle,
    SkyPalette? skyPalette,
    ReadingMotion? readingMotion,
    StarDrawing? starDrawing,
    SkyProjection? skyProjection,
  }) => PixelArt(
    pixelSize: pixelSize ?? this.pixelSize,
    place: place ?? this.place,
    method: method ?? this.method,
    samples: samples,
    colors: colors,
    dither: dither ?? this.dither,
    ditherStrength: ditherStrength ?? this.ditherStrength,
    sharpness: sharpness ?? this.sharpness,
    contrast: contrast ?? this.contrast,
    saturation: saturation,
    gamma: gamma ?? this.gamma,
    framesPerSecond: framesPerSecond ?? this.framesPerSecond,
    animationStepsPerSecond:
        animationStepsPerSecond ?? this.animationStepsPerSecond,
    twinklesPerSecond: twinklesPerSecond ?? this.twinklesPerSecond,
    readingTwinklesPerSecond:
        readingTwinklesPerSecond ?? this.readingTwinklesPerSecond,
    effects: effects ?? this.effects,
    upscaling: upscaling ?? this.upscaling,
    nebulaBrightness: nebulaBrightness ?? this.nebulaBrightness,
    skyColorfulness: skyColorfulness ?? this.skyColorfulness,
    gasStyle: gasStyle ?? this.gasStyle,
    landingZoom: landingZoom ?? this.landingZoom,
    skyStyle: skyStyle ?? this.skyStyle,
    skyPalette: skyPalette ?? this.skyPalette,
    readingMotion: readingMotion ?? this.readingMotion,
    starDrawing: starDrawing ?? this.starDrawing,
    skyProjection: skyProjection ?? this.skyProjection,
  );
}

/// What draws the stars of [PixelArtEffect.stars].
enum StarDrawing {
  /// The CPU draws each star of the sky's catalog as squares, under the hole's
  /// layer. Each star moves by device pixels.
  squares,

  /// A shader draws stars at random places, at most one in each cell of a
  /// grid on the sky, with the shapes of [StarStyle.sparkling]. Near the hole,
  /// a star is as long as the hole stretches it.
  shader,

  /// As [shader], but where the hole stretches the sky, a star is a thin arc
  /// that grows faster than the sky: 6 art pixels longer for a medium star
  /// where the hole stretches the sky to twice its size.
  shaderArcs;

  bool get isShader => this != squares;
}

/// How the sky follows the camera as it turns.
enum SkyProjection {
  /// As the bodies: each pixel shows the sky in the direction of its ray. As
  /// the camera turns, a star at the screen's edge moves faster than one in
  /// its middle, so the stars of [StarDrawing.isShader] cross their art pixels
  /// at different times.
  perspective,

  /// The stars of [StarDrawing.isShader] lie on a panorama: a picture of all
  /// directions, which slides as one when the camera turns or tilts. No star
  /// moves against the others, but the stars slowly slide over the clouds.
  starsOnPanorama,

  /// The stars and the clouds lie on one panorama.
  skyOnPanorama;

  bool get hasStarsOnPanorama => this != perspective;

  bool get hasCloudsOnPanorama => this == skyOnPanorama;
}

/// How the small scene grows to the size of the screen.
enum Upscaling {
  /// Each art pixel is a square of one color.
  nearest(FilterQuality.none),

  bilinear(FilterQuality.low),

  bicubic(FilterQuality.high),

  /// `shaders/scale2x.frag` cuts the corners of the stairs, then [nearest].
  /// CanvasKit copies its image through the CPU.
  scale2x(FilterQuality.none);

  const Upscaling(this.filterQuality);

  final FilterQuality filterQuality;
}

/// What makes the scene look drawn, and not scaled down.
enum PixelArtEffect {
  /// The scene and each body have a few colors of their own.
  palettes,

  /// The planets and the disk have large plain shapes, without fine texture.
  shapes,

  /// The stars are small drawn shapes over clouds of a few colors. Each keeps
  /// its shape as it moves, and the hole stretches it to an arc.
  stars,

  /// With [stars], each star is brighter or dimmer for a moment at times.
  twinkling,

  /// A planet's glow has a few steps.
  glow,

  /// The hole and each body keep the same pixels as the camera moves them, and
  /// move by whole art pixels.
  snapping,

  /// With [snapping], they move smoothly between the art pixels, each on its
  /// own grid.
  gliding,

  /// With [snapping], a planet keeps its pixels until it looks different by
  /// about an art pixel.
  holding,

  /// The planets and the disk turn in steps, like a drawn animation.
  stepping,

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
  SkyStyle skyStyle,
  SkyPalette skyPalette,
  Dither dither,
  double ditherStrength,
  double contrast,
  double saturation,
  double gamma,
});

/// The art color, as RGBA bytes, for a threshold of the dither: the share of
/// the color's error, from 0 to 1, at which an art pixel takes the next color.
typedef ArtColor = int Function(double threshold);

extension LookMatcher on PixelArtLook {
  /// The color that [contrast] and [saturation] change to [color].
  Rgb beforeGrading(Rgb color) {
    final gray = 0.299 * color.red + 0.587 * color.green + 0.114 * color.blue;
    double undo(double channel) =>
        ((gray + (channel - gray) / saturation) - 0.5) / contrast + 0.5;
    return Rgb(undo(color.red), undo(color.green), undo(color.blue));
  }

  ArtColor Function(Rgb color) get matcher {
    final match = colors.matcher(ditherStrength);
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

enum PixelArtMethod {
  /// Draws the scene into an image, then the image through a shader. The
  /// shader can read the pixels around, so it can sharpen. CanvasKit copies the
  /// image through the CPU.
  image,

  /// Each of the scene's shaders changes its own colors, with no image and no
  /// sharpening.
  layers,
}

/// Where the scene is pixel art. The same places can have a soft scene.
enum PixelArtPlace {
  /// The pixels grow in a crossfade.
  everywhere,

  /// The Landing is sharp, and the pixels grow as the camera leaves it.
  sections,

  /// The scene is sharp except in a crossfade.
  crossfades,
}

enum Dither {
  none(1),
  bayer2(2),
  bayer4(4),
  bayer8(8);

  const Dither(this.size);

  /// The art pixels across one tile.
  final int size;

  /// The threshold of each pixel of a tile, row by row.
  List<double> get thresholds => [
    for (var y = 0; y < size; y++)
      for (var x = 0; x < size; x++) (_bayer(x, y, size) + 0.5) / (size * size),
  ];

  /// The place of a pixel in the order in which a Bayer matrix fills its tile.
  static int _bayer(int x, int y, int size) {
    if (size == 1) return 0;
    final half = size ~/ 2;
    final quarter = switch ((x % 2, y % 2)) {
      (0, 0) => 0,
      (1, 0) => 2,
      (0, _) => 3,
      _ => 1,
    };
    return quarter * half * half + _bayer(x ~/ 2, y ~/ 2, half);
  }
}

sealed class PixelArtColors {
  const PixelArtColors();

  ArtColor Function(Rgb color) matcher(double ditherStrength);
}

class AllColors extends PixelArtColors {
  const AllColors();

  @override
  ArtColor Function(Rgb color) matcher(double ditherStrength) => (color) {
    final bytes = color.toBytes();
    return (_) => bytes;
  };
}

/// Each channel has [count] steps.
class ChannelLevels extends PixelArtColors {
  const ChannelLevels(this.count);

  final int count;

  @override
  ArtColor Function(Rgb color) matcher(double ditherStrength) {
    final steps = count - 1;
    return (color) {
      // The square root makes the dark steps smaller, or the dither of the
      // dark sky shows as a checkerboard.
      final red = math.sqrt(color.red) * steps;
      final green = math.sqrt(color.green) * steps;
      final blue = math.sqrt(color.blue) * steps;
      return (threshold) {
        final offset = 0.5 + (threshold - 0.5) * ditherStrength;
        double level(double value) {
          final level = math.min((value + offset).floor() / steps, 1.0);
          return level * level;
        }

        return Rgb(level(red), level(green), level(blue)).toBytes();
      };
    };
  }
}

/// The lightness has [count] steps, and the hues stay as they are.
class LightnessLevels extends PixelArtColors {
  const LightnessLevels(this.count);

  final int count;

  @override
  ArtColor Function(Rgb color) matcher(double ditherStrength) {
    final steps = count - 1;
    return (color) {
      final lightness = math.max(color.okLab.$1, 1e-3);
      return (threshold) {
        final offset = 0.5 + (threshold - 0.5) * ditherStrength;
        final level = (lightness * steps + offset).floor() / steps;
        // Light k^3 times as strong is k times as light in OKLab, with the
        // same hue.
        final gain = math.pow(level / lightness, 3 / 2.2).toDouble();
        return Rgb(
          color.red * gain,
          color.green * gain,
          color.blue * gain,
        ).toBytes();
      };
    };
  }
}

class PaletteColors extends PixelArtColors {
  const PaletteColors(this.palette);

  final List<Color> palette;

  /// Mixes the two colors of the palette that come nearest to a color.
  @override
  ArtColor Function(Rgb color) matcher(double ditherStrength) {
    final palette = [
      for (final color in this.palette)
        PaletteColor(Rgb(color.r, color.g, color.b)),
    ];
    return (color) {
      final lab = color.okLab;
      final first = palette.nearestTo(lab);
      // The second color lies on the other side of the color, so the two
      // average to it.
      final error = lab - first.okLab;
      final second = palette.nearestTo(lab + error);
      final between = second.okLab - first.okLab;
      final squaredLength = between.dot(between);
      final share = squaredLength > 0 ? error.dot(between) / squaredLength : 0;
      return (threshold) =>
          (share * ditherStrength > threshold ? second : first).bytes;
    };
  }
}

/// Each color goes to the ramp with the nearest hue, and there to the tone with
/// the nearest lightness.
class RampColors extends PixelArtColors {
  const RampColors(
    this.ramps, {
    this.firstRampError = 1,
    this.ditheredRamps,
    this.hasHardDarkestSteps = false,
  });

  final List<Ramp> ramps;

  /// How many of the first [ramps] dither. The others have hard edges between
  /// their tones. Null dithers all of them.
  final int? ditheredRamps;

  /// Whether a color between the darkest two tones of a ramp takes one of
  /// them, also in a ramp that dithers, and the lighter only near it.
  final bool hasHardDarkestSteps;

  /// How much an error counts in the first ramp. Below 1, colors without much
  /// hue go there.
  final double firstRampError;

  @override
  ArtColor Function(Rgb color) matcher(double ditherStrength) {
    final ramps = [
      for (final ramp in this.ramps)
        [
          for (final color in ramp)
            PaletteColor(Rgb(color.r, color.g, color.b)),
        ],
    ];
    return (color) {
      final lab = color.okLab;
      ({
        PaletteColor darker,
        PaletteColor lighter,
        double share,
        int ramp,
        int step,
      })?
      nearest;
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
          nearest = (
            darker: darker,
            lighter: lighter,
            share: share,
            ramp: rampIndex,
            step: index,
          );
        }
      }
      final (:darker, :lighter, :share, :ramp, :step) = nearest!;
      if (step == 0 && hasHardDarkestSteps) {
        return (_) => (share > 0.8 ? lighter : darker).bytes;
      }
      final strength = ramp < (ditheredRamps ?? ramps.length)
          ? ditherStrength
          : 0;
      return (threshold) =>
          (share > 0.5 + (threshold - 0.5) * strength ? lighter : darker).bytes;
    };
  }
}

/// The looks to compare.
enum PixelArtStyle {
  /// Large pixels and nothing else, to show what the other steps add.
  raw(PixelArt(pixelSize: 4, samples: 1)),

  /// Small pixels, with flat bands of color and no dither.
  crisp(
    PixelArt(
      pixelSize: 3,
      colors: LightnessLevels(14),
      sharpness: 0.7,
      contrast: 1.05,
      saturation: 1.15,
    ),
  ),

  /// A 16-bit console: a fine Bayer dither over a few steps of each channel.
  console(
    PixelArt(
      pixelSize: 3,
      colors: ChannelLevels(8),
      dither: Dither.bayer4,
      sharpness: 0.6,
      contrast: 1.08,
      saturation: 1.2,
    ),
  ),

  /// The site's own colors, and a few blues for the sky and the planets.
  spacetime(
    PixelArt(
      pixelSize: 3,
      colors: PaletteColors(spacetimePalette),
      dither: Dither.bayer4,
      sharpness: 0.6,
      saturation: 1.1,
    ),
  ),

  /// One amber tube: six tones.
  amber(
    PixelArt(
      pixelSize: 3,
      colors: PaletteColors(amberPalette),
      dither: Dither.bayer8,
      sharpness: 0.8,
      gamma: 1.15,
    ),
  ),

  /// Drawn, not scaled down: each object has plain shapes and its own ramp of
  /// colors, and a narrow checkerboard joins two tones.
  sprite(
    PixelArt(
      pixelSize: 5,
      colors: LightnessLevels(14),
      skyColorfulness: 1,
      gasStyle: GasStyle.swirls,
      landingZoom: 1.12,
      skyStyle: SkyStyle.puffs,
      readingMotion: ReadingMotion.held,
      readingTwinklesPerSecond: 1.5,
      dither: Dither.bayer2,
      ditherStrength: 0.4,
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
        PixelArtEffect.stepping,
        PixelArtEffect.closeUp,
        PixelArtEffect.dissolve,
        PixelArtEffect.labels,
      },
    ),
  );

  const PixelArtStyle(this.look);

  final PixelArt look;
}
