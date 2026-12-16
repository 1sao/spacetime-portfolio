import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../space/rgb.dart';
import 'puffs.dart';
import 'ramps.dart';
import 'sky_map.dart';
import 'sky_noise.dart';
import 'sky_style.dart';

/// The sky's clouds: how light they are, and how warm their hue is, on a
/// lattice on the faces of a cube around the camera.
class Nebula {
  Nebula._(this._stops, this._hues);

  factory Nebula.compute() {
    final clouds = SkyNoise(
      seed: _cloudSeed,
      largestShapeSize: 0.5,
      layerCount: 5,
    );
    final warmth = SkyMap.toward(
      _cells ~/ _coarseFactor,
      SkyNoise(
        seed: _warmthSeed,
        largestShapeSize: 0.8,
        layerCount: 2,
      ).valueToward,
    );
    final [coldest, middle, warmest] = warmth.quantilesAt([0.1, 0.5, 0.9]);
    return Nebula._(
      SkyMap.toward(
        _cells,
        (direction) => _cloudStrength * clouds.valueToward(direction),
      ),
      warmth.map((value) => (value - middle) / (warmest - coldest)),
    );
  }

  /// The cells across a face of the lattice of the clouds' light.
  static const _cells = 192;

  static const _cloudSeed = 4;
  static const _warmthSeed = 8;

  /// How much lighter the clouds are for each unit of their noise, in stops:
  /// one more stop is twice as much light.
  static const _cloudStrength = 1.5;

  /// The cells of the nebula across one of the maps of its large clouds.
  static const _coarseFactor = 4;

  /// The light of the clouds in each cell, in stops.
  final SkyMap _stops;

  /// From cold to warm, mostly from -0.5 to 0.5. 0 is the middle of the sky.
  final SkyMap _hues;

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
    switch (style) {
      case .drawn:
        final colors = colorsOf(ramps.single);
        return (
          image: await _imageOf(
            _drawnTones.cells,
            (index) =>
                colors[(_drawnTones.values[index] * _stepsPerTone).round()],
          ),
          cells: _drawnTones.cells,
        );
      case .puffs:
        final [coldColors, warmColors] = [
          for (final ramp in ramps) colorsOf(ramp),
        ];
        return (
          image: await _imageOf(
            _puffTones.cells,
            (index) =>
                (_puffs.hues.values[index] < 0
                ? coldColors
                : warmColors)[(_puffTones.values[index] * _stepsPerTone)
                    .round()],
          ),
          cells: _puffTones.cells,
        );
    }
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
    _cells * _puffFactor,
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
    final fine = stops.blurred(1);
    final coarse = stops.shrunk(_coarseFactor).blurred(1).blurred(1);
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

  static const _stepsPerTone = 64;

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
  /// [seamWidth] of the middle between two.
  double seamed(double seamWidth) {
    final whole = floorToDouble();
    final blend = ((this - whole - 0.5) / seamWidth + 0.5).clamp(0.0, 1.0);
    return whole + blend * blend * (3 - 2 * blend);
  }
}
