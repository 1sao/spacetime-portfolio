import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart' show Vector3;

import 'sky_map.dart';

/// Round puffs all over the sky, of which a pixel artist builds clouds.
///
/// [heights] has, for each cell, the height of the highest puff over it: 0 at
/// a puff's edge and where no puff is, up to 1 in the middle of the largest
/// puffs. [shades] has how much light that puff gets there from a point of the
/// sky: from -1 on its far side to 1 on the side toward the point. [hues] has
/// that puff's hue, from cold to warm, and where no puff is, the sky's.
class Puffs {
  Puffs._(this.heights, this.shades, this.hues);

  /// [lightSource] is the direction of the point that lights the puffs.
  /// [hueAt] gives the hue of the sky in a direction, from cold to warm.
  factory Puffs.over(
    int cells, {
    required Vector3 lightSource,
    required double Function(Vector3 direction) hueAt,
  }) {
    final heights = SkyMap(cells);
    final shades = SkyMap(cells);
    final hues = SkyMap(cells);
    final random = math.Random(_seed);
    final slopes = [
      for (var cell = 0; cell < cells; cell++)
        math.tan((cell + 0.5 - 0.5 * cells) * (math.pi / 2 / cells)),
    ];
    final grid = SkyMap(_grid);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < _grid; y++) {
        for (var x = 0; x < _grid; x++) {
          final middle = grid.directionAt(
            face,
            x + random.nextDouble(),
            y + random.nextDouble(),
          );
          final radius =
              _minRadius +
              (_maxRadius - _minRadius) *
                  math.pow(random.nextDouble(), 1.5).toDouble();
          // Move the hue of each puff a little, so that cold and warm puffs
          // mix where cold and warm clouds meet.
          final hue =
              hueAt(middle) + _maxHueChange * (2 * random.nextDouble() - 1);
          _addPuff(
            middle,
            radius,
            hue: hue,
            lightSource: lightSource,
            slopes: slopes,
            heights: heights,
            shades: shades,
            hues: hues,
          );
        }
      }
    }
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
          final index = hues.indexOf(face, x, y);
          if (heights.values[index] == 0) {
            hues.values[index] = hueAt(hues.directionOf(face, x, y));
          }
        }
      }
    }
    return Puffs._(heights, shades, hues);
  }

  /// The puffs across a face: one in each square of a grid of this many
  /// squares, at a random place in it.
  static const _grid = 56;

  /// In radians.
  static const _minRadius = 0.72 * math.pi / 180;
  static const _maxRadius = 2 * math.pi / 180;

  /// The most that a puff's hue differs from the sky's at its middle, from
  /// cold to warm. 1 is about the range from the sky's coldest clouds to its
  /// warmest.
  static const _maxHueChange = 0.3;

  /// The same puffs on every visit.
  static const _seed = 7;

  /// The light's angle from the sky toward the viewer: at 0, the light comes
  /// from straight ahead and every puff is lightest in its middle.
  static const _lightAngle = 50 * math.pi / 180;

  final SkyMap heights;
  final SkyMap shades;
  final SkyMap hues;

  static void _addPuff(
    Vector3 middle,
    double radius, {
    required double hue,
    required Vector3 lightSource,
    required List<double> slopes,
    required SkyMap heights,
    required SkyMap shades,
    required SkyMap hues,
  }) {
    final cells = heights.cells;
    final cosRadius = math.cos(radius);
    final height = radius / _maxRadius;
    // Toward the light along the sky, at the puff's middle.
    final toLight = (lightSource - middle * lightSource.dot(middle))
      ..normalize();
    final (sideLight, frontLight) = (
      math.sin(_lightAngle) / math.sin(radius),
      math.cos(_lightAngle),
    );
    // A cell spans about the same angle across the whole face, a little more
    // near its corners.
    final reach = radius / (math.pi / 2 / cells) * 1.25 + 1;
    for (var face = 0; face < 6; face++) {
      final (normal, across, along) = SkyMap.axesOf(face);
      final ahead = middle.dot(normal);
      if (ahead < 0.25) continue;
      double placeAlong(Vector3 axis) =>
          math.atan(middle.dot(axis) / ahead) / (math.pi / 2 / cells) +
          0.5 * cells;
      final (x, y) = (placeAlong(across), placeAlong(along));
      final (left, right) = (
        math.max(0, (x - reach).floor()),
        math.min(cells - 1, (x + reach).ceil()),
      );
      final (top, bottom) = (
        math.max(0, (y - reach).floor()),
        math.min(cells - 1, (y + reach).ceil()),
      );
      if (left > right || top > bottom) continue;
      final (middleAcross, middleAlong) = (
        middle.dot(across),
        middle.dot(along),
      );
      final (lightAhead, lightAcross, lightAlong) = (
        toLight.dot(normal),
        toLight.dot(across),
        toLight.dot(along),
      );
      for (var row = top; row <= bottom; row++) {
        final slopeY = slopes[row];
        var index = heights.indexOf(face, left, row);
        for (var column = left; column <= right; column++, index++) {
          final slopeX = slopes[column];
          final length = math.sqrt(1 + slopeX * slopeX + slopeY * slopeY);
          final cosine =
              (ahead + slopeX * middleAcross + slopeY * middleAlong) / length;
          if (cosine <= cosRadius) continue;
          // From 0 in the middle to 1 at the edge, squared.
          final edgeShare = (1 - cosine) / (1 - cosRadius);
          final rise = math.sqrt(1 - edgeShare);
          if (height * rise <= heights.values[index]) continue;
          heights.values[index] = height * rise;
          hues.values[index] = hue;
          final towardLight =
              (lightAhead + slopeX * lightAcross + slopeY * lightAlong) /
              length;
          shades.values[index] = (towardLight * sideLight + rise * frontLight)
              .clamp(-1.0, 1.0);
        }
      }
    }
  }
}
