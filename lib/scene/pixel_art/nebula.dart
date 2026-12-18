import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../../space/rgb.dart';
import '../render/shader/image_of_pixels.dart';
import '../render/sky/sky_image.dart';
import 'cube_face.dart';
import 'hole_layer_ramps.dart';
import 'nebula_look.dart';
import 'puffs.dart';
import 'ramp.dart';
import 'sky_map.dart';

/// The sky's clouds, as a pixel artist would draw them: a few tones of light,
/// cold or warm, built of round puffs.
class Nebula {
  Nebula._(this._look, {required this._cloudLight, required this._hues});

  factory Nebula.compute({NebulaLook? look}) {
    final nebulaLook = look ?? NebulaLook.landing;
    final clouds = nebulaLook.clouds.noise;
    final warmth = SkyMap.toward(
      FaceGrid(
        cellsAcrossFace: nebulaLook.cellsAcrossFace ~/ nebulaLook.coarseFactor,
      ),
      valueToward: nebulaLook.warmth.noise.valueToward,
    );
    final [coldest, middle, warmest] = warmth.quantilesAt([0.1, 0.5, 0.9]);
    return Nebula._(
      nebulaLook,
      cloudLight: SkyMap.toward(
        FaceGrid(cellsAcrossFace: nebulaLook.cellsAcrossFace),
        valueToward: (direction) =>
            nebulaLook.cloudStrength * clouds.valueToward(direction),
      ),
      hues: warmth.map((value) => (value - middle) / (warmest - coldest)),
    );
  }

  final NebulaLook _look;

  /// The light of the clouds in each cell, in stops: one more stop is twice
  /// as much light.
  final SkyMap _cloudLight;

  /// The warmth of the clouds in each coarse cell. Below 0 is cold. 0 is the
  /// median warmth of the sky, and 8 cells in 10 are from about -0.5 to 0.5.
  final SkyMap _hues;

  /// Bakes these clouds into a [SkyImage]. [lightToStore] turns each color,
  /// from 0 to 1 as the screen shows it, into the light that the image stores.
  Future<SkyImage> toImage({
    required SkyRamps ramps,
    required Rgb Function(Rgb color) lightToStore,
  }) async {
    List<int> pixelsOf(Ramp ramp) => [
      for (
        var step = 0;
        step <= (ramp.artColors.length - 1) * _stepsPerTone;
        step++
      )
        lightToStore(
          ramp.colorAt((step / _stepsPerTone).seamed(seamWidth: _seamWidth)),
        ).storedPixel,
    ];
    final (coldPixels, warmPixels) = (
      pixelsOf(ramps.cold),
      pixelsOf(ramps.warm),
    );
    final tones = _puffTones;
    return SkyImage(
      await _imageOf(
        tones.grid,
        pixelAt: (index) => (_puffs.hues.values[index] < 0
            ? coldPixels
            : warmPixels)[(tones.values[index] * _stepsPerTone).round()],
      ),
      cells: tones.grid.cellsAcrossFace,
    );
  }

  late final Puffs _puffs = Puffs.over(
    FaceGrid(cellsAcrossFace: _look.cellsAcrossFace * _look.puffFactor),
    look: _look.puffs,
    hueAt: _hues.valueToward,
  );

  late final SkyMap _puffTones = _puffTonesOf(_composedLight());

  /// The light of the clouds in each cell, in stops: the large clouds, their
  /// fine detail, the band and the light from one side.
  SkyMap _composedLight() {
    // Blur the fine detail over 3 by 3 cells. Without this, one cell can
    // stand out from all cells around it as a lone speck.
    final fine = _cloudLight.blurred(reach: 1);
    // Blur the large clouds twice, to give them soft edges.
    final largeClouds = _cloudLight
        .shrunk(factor: _look.coarseFactor)
        .blurred(reach: 1)
        .blurred(reach: 1);
    final middle = largeClouds.quantile(0.5);
    final bandAndSideLight = SkyMap.generate(
      largeClouds.grid,
      valueOfCell: (cell) =>
          _bandAndSideLightAt(cell, largeClouds: largeClouds),
    );
    return SkyMap.generate(
      _cloudLight.grid,
      valueOfCell: (cell) {
        final cloud = largeClouds.valueAtMiddleOf(cell);
        final detail = (fine[cell] - cloud).clamp(-0.6, 0.8);
        return (2 * (cloud - middle)).flattenedAbove(knee: 0.3) +
            _look.detailStrength * detail +
            bandAndSideLight.valueAtMiddleOf(cell);
      },
    );
  }

  double _bandAndSideLightAt(SkyCell cell, {required SkyMap largeClouds}) {
    final direction = cell.direction;
    final sideLight = _look.sideLight;
    final toward = (direction + sideLight.toLight * sideLight.readDistance)
      ..normalize();
    final riseTowardLight = largeClouds.valueToward(toward) - largeClouds[cell];
    return _look.band.lightToward(direction) +
        sideLight.strength * riseTowardLight;
  }

  /// The tone of each cell of the puffs, from 0 for the darkest, on
  /// [NebulaLook.puffFactor] times as many cells across as [light].
  SkyMap _puffTonesOf(SkyMap light) {
    final (puffs, puffLook) = (_puffs, _look.puffs);
    final puffedLight = SkyMap.generate(
      puffs.heights.grid,
      valueOfCell: (cell) {
        return light.valueAtMiddleOf(cell) +
            puffLook.strength *
                (puffs.heights[cell] +
                    puffLook.shadeStrength * puffs.shades[cell]);
      },
    );
    // Blur the tones over 3 by 3 cells. Without this, one cell can stand out
    // from all cells around it as a lone speck.
    return _tonesByShare(
      puffedLight,
      _look.shareOfSkyPerTone,
    ).blurred(reach: 1);
  }

  /// The tone of each cell of [light], from 0 for the darkest. Each tone gets
  /// its share of the cells from [shares], from the darkest tone. Between two
  /// tones, the tone rises in step with the light.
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

  /// The steps of the image's colors from one tone to the next.
  static const _stepsPerTone = 64;

  /// The part of the way from one tone to the next where their colors blend,
  /// from 0 to 1. On the rest of the way, the color stays flat, as a pixel
  /// artist paints it.
  static const _seamWidth = 0.2;

  /// The faces of the sky in two rows of three, with [pixelAt] each cell's
  /// index in a [SkyMap] of [grid].
  static Future<Image> _imageOf(
    FaceGrid grid, {
    required int Function(int index) pixelAt,
  }) {
    final cells = grid.cellsAcrossFace;
    final (width, height) = (3 * cells, 2 * cells);
    final pixels = Uint32List(width * height);
    for (final face in CubeFace.values) {
      final (column, row) = (face.index % 3, face.index ~/ 3);
      for (var y = 0; y < cells; y++) {
        var pixel = (row * cells + y) * width + column * cells;
        for (var x = 0; x < cells; x++, pixel++) {
          pixels[pixel] = pixelAt(grid.indexOf(face, x: x, y: y));
        }
      }
    }
    return imageOfPixels(pixels, width: width, height: height);
  }
}

extension on Rgb {
  /// The pixel that stores this light, from 0 to 2 in each channel, as the
  /// square root of half of it. Dark colors keep more of their steps this way.
  int get storedPixel {
    int byte(double channel) =>
        (math.sqrt((channel / 2).clamp(0.0, 1.0)) * 255).round();
    return 0xFF000000 | byte(blue) << 16 | byte(green) << 8 | byte(red);
  }
}

extension on double {
  /// This brightness, rising only a tenth as fast above [knee]. Without this,
  /// the lightest clouds all reach the lightest tone.
  double flattenedAbove({required double knee}) =>
      this < knee ? this : knee + 0.1 * (this - knee);

  /// This tone, held at the whole tone below it, except in a band [seamWidth]
  /// wide around the middle between two whole tones, where it moves smoothly
  /// to the next one.
  double seamed({required double seamWidth}) {
    final whole = floorToDouble();
    final blend = ((this - whole - 0.5) / seamWidth + 0.5).clamp(0.0, 1.0);
    return whole + blend * blend * (3 - 2 * blend);
  }
}
