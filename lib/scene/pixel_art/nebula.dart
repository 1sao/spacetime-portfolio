import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../../space/rgb.dart';
import 'ramps.dart';
import 'sky_map.dart';
import 'star_nest.dart';

/// The clouds of [StarNest] without its stars, as two numbers for each cell of
/// a coarser lattice.
///
/// Star Nest's clouds differ little in color: they are all a brown gray. Here
/// the same differences go from teal over blue and violet to red.
class Nebula {
  Nebula._(this._tones, this._hues) : cells = _tones.cells;

  factory Nebula.of(StarNest nest) {
    final cells = nest.cells ~/ _nestCells;
    final light = SkyMap(cells);
    final warmth = SkyMap(cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
          final index = light.indexOf(face, x, y);
          final cloud = _cloudAt(nest, face, x * _nestCells, y * _nestCells);
          light.values[index] = cloud.light;
          warmth.values[index] = cloud.warmth;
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

    final tones = SkyMap(cells);
    final hues = SkyMap(cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
          final index = tones.indexOf(face, x, y);
          final (coarseX, coarseY) = (
            (x + 0.5) / _coarseFactor,
            (y + 0.5) / _coarseFactor,
          );
          final cloud = coarse.sampleAt(face, coarseX, coarseY);
          final brightness = 2 * (cloud - middle);
          // The brightest clouds would look like planets.
          tones.values[index] =
              (brightness < 0.3 ? brightness : 0.3 + 0.1 * (brightness - 0.3)) +
              (1.1 * (fine.values[index] - cloud)).clamp(-0.6, 0.8);
          hues.values[index] =
              (coarseWarmth.sampleAt(face, coarseX, coarseY) - middleWarmth) /
              warmthRange;
        }
      }
    }
    return Nebula._(tones, hues);
  }

  /// The cells of the nest across one of the nebula's.
  static const _nestCells = 3;

  /// The cells of the nebula across one of the maps of its large clouds.
  static const _coarseFactor = 4;

  /// How light each cell is. 0 is the middle of the sky.
  final SkyMap _tones;

  /// From cold to warm, mostly from -0.5 to 0.5. 0 is the middle of the sky.
  final SkyMap _hues;

  final int cells;

  /// The light between the stars of a cell, and how much more of it is red than
  /// blue.
  static ({double light, double warmth}) _cloudAt(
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
        ? (light: math.max(average, 1e-3), warmth: 0)
        : (light: sum / count, warmth: warmth / sum);
  }

  /// As `shaders/sky_cache.frag` stores a sky. [ramps] go from cold to warm.
  /// [change] gets each color from 0 to 1, as the screen shows it, and returns
  /// the light to store.
  Future<Image> toImage({
    required List<Ramp> ramps,
    required double brightness,
    required Rgb Function(Rgb color) change,
  }) async {
    final colors = _storedColors(ramps, brightness, change);
    final pixels = Uint32List(3 * cells * 2 * cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        var pixel = ((face ~/ 3) * cells + y) * 3 * cells + (face % 3) * cells;
        var index = _tones.indexOf(face, 0, y);
        for (var x = 0; x < cells; x++, pixel++, index++) {
          final hue = (1 + 1.6 * _hues.values[index]).round().clamp(
            0,
            ramps.length - 1,
          );
          final tone = (1.3 + 1.7 * _tones.values[index]).clamp(
            0.0,
            _maxTone.toDouble(),
          );
          pixels[pixel] =
              colors[hue * _toneSteps + (tone * _stepsPerTone).round()];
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

  static const _maxTone = 3;
  static const _stepsPerTone = 64;
  static const _toneSteps = _maxTone * _stepsPerTone + 1;

  /// The pixel of every tone of each ramp.
  Uint32List _storedColors(
    List<Ramp> ramps,
    double brightness,
    Rgb Function(Rgb color) change,
  ) {
    int byte(double light) =>
        (math.sqrt((light / 2).clamp(0.0, 1.0)) * 255).round();
    final colors = Uint32List(ramps.length * _toneSteps);
    for (final (hue, ramp) in ramps.indexed) {
      for (var step = 0; step < _toneSteps; step++) {
        final color = change(ramp.colorAt(step / _stepsPerTone * brightness));
        colors[hue * _toneSteps + step] =
            0xFF000000 |
            byte(color.blue) << 16 |
            byte(color.green) << 8 |
            byte(color.red);
      }
    }
    return colors;
  }
}
