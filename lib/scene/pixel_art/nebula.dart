import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../space/rgb.dart';
import 'puffs.dart';
import 'ramps.dart';
import 'sky_map.dart';
import 'sky_style.dart';
import 'star_nest.dart';

/// The clouds of [StarNest] without its stars, as two numbers for each cell of
/// a coarser lattice.
///
/// Star Nest's clouds differ little in color: they are all a brown gray. Here
/// the same differences go from teal over blue and violet to red.
class Nebula {
  Nebula._(this._stops, this._shapes, this._details, this._hues, this.starLight)
    : cells = _shapes.cells;

  factory Nebula.of(StarNest nest) {
    final cells = nest.cells ~/ _nestCells;
    final light = SkyMap(cells);
    final warmth = SkyMap(cells);
    final starLight = SkyMap(cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
          final index = light.indexOf(face, x, y);
          final cloud = _cloudAt(nest, face, x * _nestCells, y * _nestCells);
          light.values[index] = cloud.light;
          warmth.values[index] = cloud.warmth;
          starLight.values[index] = cloud.starLight;
        }
      }
    }

    final stops = light.map((light) => math.log(light) / math.ln2);
    final fine = stops.blurred(1);
    final coarse = stops.shrunk(_coarseFactor).blurred(1).blurred(1);
    final middle = coarse.quantile(0.5);
    final coarseWarmth = warmth
        .shrunk(_coarseFactor)
        .blurred(1)
        .blurred(1)
        .blurred(2);
    final middleWarmth = coarseWarmth.quantile(0.5);
    final warmthRange = coarseWarmth.quantile(0.9) - coarseWarmth.quantile(0.1);

    final shapes = SkyMap(cells);
    final details = SkyMap(cells);
    final hues = SkyMap(cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
          final index = shapes.indexOf(face, x, y);
          final (coarseX, coarseY) = (
            (x + 0.5) / _coarseFactor,
            (y + 0.5) / _coarseFactor,
          );
          final cloud = coarse.sampleAt(face, coarseX, coarseY);
          final brightness = 2 * (cloud - middle);
          // The brightest clouds would look like planets.
          shapes.values[index] = brightness < 0.3
              ? brightness
              : 0.3 + 0.1 * (brightness - 0.3);
          details.values[index] = fine.values[index] - cloud;
          hues.values[index] =
              (coarseWarmth.sampleAt(face, coarseX, coarseY) - middleWarmth) /
              warmthRange;
        }
      }
    }
    return Nebula._(stops, shapes, details, hues, starLight);
  }

  /// The cells of the nest across one of the nebula's.
  static const _nestCells = 3;

  /// The cells of the nebula across one of the maps of its large clouds.
  static const _coarseFactor = 4;

  /// The light between the stars of each cell, in stops: one more is twice
  /// as much light.
  final SkyMap _stops;

  /// How light each cell's large clouds are. 0 is the middle of the sky.
  final SkyMap _shapes;

  /// How much lighter each cell is than its large clouds.
  final SkyMap _details;

  /// From cold to warm, mostly from -0.5 to 0.5. 0 is the middle of the sky.
  final SkyMap _hues;

  final int cells;

  /// The light of each cell's stars over the light between them, as an
  /// average over the cell.
  final SkyMap starLight;

  /// The light between the stars of a cell, how much more of it is red than
  /// blue, and the light of its stars over that.
  static ({double light, double warmth, double starLight}) _cloudAt(
    StarNest nest,
    int face,
    int left,
    int top,
  ) {
    final light = nest.light;
    final start = light.indexOf(face, left, top);
    double valueAt(int x, int y) => light.values[start + y * light.cells + x];
    var average = 0.0;
    for (var y = 0; y < _nestCells; y++) {
      for (var x = 0; x < _nestCells; x++) {
        average += valueAt(x, y);
      }
    }
    average /= _nestCells * _nestCells;
    var (sum, warmth, count) = (0.0, 0.0, 0);
    for (var y = 0; y < _nestCells; y++) {
      for (var x = 0; x < _nestCells; x++) {
        final value = valueAt(x, y);
        // A star is brighter than most of the cells around it.
        if (value > average) continue;
        final (:red, :blue) = nest.colorAt(face, left + x, top + y);
        sum += value;
        warmth += red - blue;
        count++;
      }
    }
    return count == 0 || sum == 0
        ? (light: math.max(average, 1e-3), warmth: 0, starLight: 0)
        : (
            light: sum / count,
            warmth: warmth / sum,
            starLight: average - sum / count,
          );
  }

  /// As `shaders/sky_cache.frag` stores a sky, with its cells across a face.
  /// [ramps] go from cold to warm. [change] gets each color from 0 to 1, as
  /// the screen shows it, and returns the light to store.
  Future<({Image image, int cells})> toImage({
    required List<Ramp> ramps,
    required double brightness,
    required SkyStyle style,
    required Rgb Function(Rgb color) change,
  }) async {
    List<int> colorsOf(Ramp ramp) => [
      for (var step = 0; step <= (ramp.length - 1) * _stepsPerTone; step++)
        _stored(
          change(
            ramp.colorAt(
              (step / _stepsPerTone * brightness).seamed(style.seamWidth),
            ),
          ),
        ),
    ];
    if (style == .drawn) {
      final colors = colorsOf(ramps.single);
      return (
        image: await _imageOf(
          _drawnTones.cells,
          (index) =>
              colors[(_drawnTones.values[index] * _stepsPerTone).round()],
        ),
        cells: _drawnTones.cells,
      );
    }
    if (style == .puffs) {
      final [coldColors, warmColors] = [
        for (final ramp in ramps) colorsOf(ramp),
      ];
      return (
        image: await _imageOf(
          _puffTones.cells,
          (index) => (_puffs.hues.values[index] < 0
              ? coldColors
              : warmColors)[(_puffTones.values[index] * _stepsPerTone).round()],
        ),
        cells: _puffTones.cells,
      );
    }
    final colors = _storedColors(ramps, brightness, style.seamWidth, change);
    return (
      image: await _imageOf(cells, (index) {
        final hue = (1 + 1.6 * _hues.values[index]).round().clamp(
          0,
          ramps.length - 1,
        );
        final light =
            _shapes.values[index] +
            (style.details * _details.values[index]).clamp(-0.6, 0.8);
        final tone = (1.3 + 1.7 * light).clamp(0.0, _maxTone.toDouble());
        return colors[hue * _toneSteps + (tone * _stepsPerTone).round()];
      }),
      cells: cells,
    );
  }

  /// The faces of the sky in two rows of three, [pixelAt] each cell's index in
  /// a [SkyMap] of [cells].
  static Future<Image> _imageOf(int cells, int Function(int index) pixelAt) {
    final pixels = Uint32List(3 * cells * 2 * cells);
    var index = 0;
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        var pixel = ((face ~/ 3) * cells + y) * 3 * cells + (face % 3) * cells;
        for (var x = 0; x < cells; x++, pixel++, index++) {
          pixels[pixel] = pixelAt(index);
        }
      }
    }
    final image = Completer<Image>();
    decodeImageFromPixels(
      pixels.buffer.asUint8List(),
      3 * cells,
      2 * cells,
      PixelFormat.rgba8888,
      image.complete,
    );
    return image.future;
  }

  /// The share of the sky that has each tone of [SkyStyle.drawn], from the
  /// darkest.
  static const _drawnShares = [0.6, 0.18, 0.11, 0.065, 0.035, 0.01];

  /// Across the band that [SkyStyle.drawn] gathers its clouds in: a great
  /// circle that crosses the Landing from its lower left to its upper right,
  /// moved a little above the hole.
  static final _bandNormal = Vector3(0.342, -0.933, -0.112);
  static const _bandOffset = -0.2;
  static const _bandWidth = 0.25;

  /// How much lighter a cloud is in the middle of the band than far from it,
  /// in stops.
  static const _bandStrength = 1.2;

  /// Where the light on the clouds of [SkyStyle.drawn] comes from: the upper
  /// left of the Landing.
  static final _toLight = Vector3(-0.707, 0.702, 0.084);

  /// How much lighter a cloud's side toward the light is.
  static const _sideLightStrength = 30.0;

  late final SkyMap _drawnTones = _tonesByShare(
    _composedLight(_stops, SkyStyle.drawn.details),
    _drawnShares,
  ).blurred(1);

  late final Puffs _puffs = Puffs.over(
    cells * _puffFactor,
    lightSource: _lightSource,
    hueAt: _hues.valueToward,
  );

  late final SkyMap _puffTones = _puffTonesOf(
    _composedLight(_stops, SkyStyle.puffs.details),
    _puffs,
  );

  /// The light of the clouds of [SkyStyle.drawn] in each cell, in stops: the
  /// large clouds, their fine detail by [details], the band and the light from
  /// one side.
  static SkyMap _composedLight(SkyMap stops, double details) {
    // Take out the glow around each star: it is less than 5 cells wide.
    final clouds = stops.smallestAround(2).largestAround(2);
    final fine = clouds.blurred(1);
    final coarse = clouds.shrunk(_coarseFactor).blurred(1).blurred(1);
    final middle = coarse.quantile(0.5);
    // The band and the light from one side, on the coarse lattice, because
    // they change slowly.
    final composition = SkyMap(coarse.cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < coarse.cells; y++) {
        for (var x = 0; x < coarse.cells; x++) {
          final index = coarse.indexOf(face, x, y);
          final direction = coarse.directionOf(face, x, y);
          final fromBand =
              (direction.dot(_bandNormal) - _bandOffset) / _bandWidth;
          final towardLight =
              coarse.valueToward((direction + _toLight * 0.02)..normalize()) -
              coarse.values[index];
          composition.values[index] =
              _bandStrength * (math.exp(-fromBand * fromBand) - 0.5) +
              _sideLightStrength * towardLight;
        }
      }
    }
    final light = SkyMap(stops.cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < light.cells; y++) {
        for (var x = 0; x < light.cells; x++) {
          final index = light.indexOf(face, x, y);
          final (coarseX, coarseY) = (
            (x + 0.5) / _coarseFactor,
            (y + 0.5) / _coarseFactor,
          );
          final cloud = coarse.sampleAt(face, coarseX, coarseY);
          final brightness = 2 * (cloud - middle);
          final shape = brightness < 0.3
              ? brightness
              : 0.3 + 0.1 * (brightness - 0.3);
          final detail = (fine.values[index] - cloud).clamp(-0.6, 0.8);
          light.values[index] =
              shape +
              details * detail +
              composition.sampleAt(face, coarseX, coarseY);
        }
      }
    }
    return light;
  }

  /// The share of the sky that has each tone of [SkyStyle.puffs], from the
  /// darkest.
  static const _puffShares = [0.55, 0.2, 0.13, 0.095, 0.025];

  /// The cells of the puffs' lattice across one of the nebula's.
  static const _puffFactor = 2;

  /// How much lighter a cloud is in the middle of the largest puff than at a
  /// puff's edge, in stops.
  static const _puffStrength = 1.6;

  /// The share of [_puffStrength] that the side of a puff toward
  /// [_lightSource] gains, and that its far side loses.
  static const _puffShadeStrength = 1.0;

  /// The point that lights the puffs of [SkyStyle.puffs]: beyond the upper
  /// left of the Landing.
  static final _lightSource = Vector3(-0.725, 0.661, -0.194);

  /// The tone of each cell of [SkyStyle.puffs], from 0 for the darkest, on a
  /// lattice of [_puffFactor] times as many cells across as [light]'s, as
  /// [puffs]'s.
  static SkyMap _puffTonesOf(SkyMap light, Puffs puffs) {
    final cells = puffs.heights.cells;
    final lumpy = SkyMap(cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
          final index = lumpy.indexOf(face, x, y);
          lumpy.values[index] =
              light.sampleAt(
                face,
                (x + 0.5) / _puffFactor,
                (y + 0.5) / _puffFactor,
              ) +
              _puffStrength *
                  (puffs.heights.values[index] +
                      _puffShadeStrength * puffs.shades.values[index]);
        }
      }
    }
    // Without the blur, a cell much lighter or darker than all around it would
    // be a lone speck.
    return _tonesByShare(lumpy, _puffShares).blurred(1);
  }

  /// The tone of each cell, from 0 for the darkest, so that each tone has its
  /// share of the cells. A tone blends into the next where the light passes
  /// the middle between them.
  static SkyMap _tonesByShare(SkyMap light, List<double> shares) {
    var darker = 0.0;
    final thresholds = light.quantilesAt([
      for (final share in shares.take(shares.length - 1)) darker += share,
    ]);
    return light.map((value) {
      var above = 0;
      while (above < thresholds.length - 1 && value > thresholds[above]) {
        above++;
      }
      final below = math.max(above - 1, 0);
      final (from, to) = (thresholds[below], thresholds[below + 1]);
      return (below + 0.5 + (value - from) / (to - from)).clamp(
        0.0,
        thresholds.length.toDouble(),
      );
    });
  }

  static const _maxTone = 3;
  static const _stepsPerTone = 64;
  static const _toneSteps = _maxTone * _stepsPerTone + 1;

  /// The pixel of every tone of each ramp. A [seamWidth] keeps most of each
  /// step at one color: see [SkyStyle.seamWidth].
  Uint32List _storedColors(
    List<Ramp> ramps,
    double brightness,
    double? seamWidth,
    Rgb Function(Rgb color) change,
  ) {
    final colors = Uint32List(ramps.length * _toneSteps);
    for (final (hue, ramp) in ramps.indexed) {
      for (var step = 0; step < _toneSteps; step++) {
        colors[hue * _toneSteps + step] = _stored(
          change(
            ramp.colorAt((step / _stepsPerTone * brightness).seamed(seamWidth)),
          ),
        );
      }
    }
    return colors;
  }

  /// The pixel that stores [light], from 0 to 2 in each channel.
  static int _stored(Rgb light) {
    int byte(double channel) =>
        (math.sqrt((channel / 2).clamp(0.0, 1.0)) * 255).round();
    return 0xFF000000 |
        byte(light.blue) << 16 |
        byte(light.green) << 8 |
        byte(light.red);
  }
}

extension on double {
  /// A tone that stays at whole tones, and moves to the next one only within
  /// [seamWidth] of the middle between two. Null leaves the tone as it is.
  double seamed(double? seamWidth) {
    if (seamWidth == null) return this;
    final whole = floorToDouble();
    final blend = ((this - whole - 0.5) / seamWidth + 0.5).clamp(0.0, 1.0);
    return whole + blend * blend * (3 - 2 * blend);
  }
}
