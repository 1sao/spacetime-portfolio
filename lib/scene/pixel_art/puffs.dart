import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart' show Vector3;

import 'cube_face.dart';
import 'nebula_look.dart';
import 'sky_map.dart';

/// A round puff on the sky.
class _Puff {
  const _Puff({required this.middle, required this.radius, required this.hue});

  /// The direction of its middle, of length 1.
  final Vector3 middle;

  /// In radians.
  final double radius;

  /// Below 0 is cold, and 0 or more is warm.
  final double hue;
}

/// Round puffs all over the sky, of which a pixel artist builds clouds.
///
/// [heights] has, for each cell, the height of the highest puff over it: 0 at
/// a puff's edge and where no puff is, up to 1 in the middle of the largest
/// puffs. [shades] has how much light that puff gets there from
/// [PuffLook.lightSource]: from -1 on its far side to 1 on the side toward
/// it. [hues] has that puff's hue, from cold to warm, and where no puff is,
/// the sky's.
class Puffs {
  /// [hueAt] gives the hue of the sky in a direction, from cold to warm.
  factory Puffs.over(
    FaceGrid grid, {
    required PuffLook look,
    required double Function(Vector3 direction) hueAt,
  }) {
    final puffs = Puffs._(grid, look);
    for (final puff in _scattered(look, hueAt: hueAt)) {
      puffs._raise(puff);
    }
    puffs.hues.forEachCell((cell) {
      if (puffs.heights[cell] == 0) puffs.hues[cell] = hueAt(cell.direction);
    });
    return puffs;
  }

  Puffs._(FaceGrid grid, this._look)
    : heights = SkyMap(grid),
      shades = SkyMap(grid),
      hues = SkyMap(grid),
      _slopes = grid.cellMiddleSlopes;

  final SkyMap heights;
  final SkyMap shades;
  final SkyMap hues;

  final PuffLook _look;

  /// [FaceGrid.cellMiddleSlopes] of [heights]'s grid.
  final List<double> _slopes;

  /// One puff in each square of a grid of [PuffLook.puffsAcrossFace] squares
  /// across each face, at a random place in it, the same on every visit.
  static Iterable<_Puff> _scattered(
    PuffLook look, {
    required double Function(Vector3 direction) hueAt,
  }) sync* {
    final random = math.Random(look.seed);
    final squares = FaceGrid(cellsAcrossFace: look.puffsAcrossFace);
    for (final face in CubeFace.values) {
      for (var y = 0; y < look.puffsAcrossFace; y++) {
        for (var x = 0; x < look.puffsAcrossFace; x++) {
          final middle = squares.directionAt(
            face,
            x: x + random.nextDouble(),
            y: y + random.nextDouble(),
          );
          final radius =
              look.minRadius +
              (look.maxRadius - look.minRadius) *
                  math.pow(random.nextDouble(), 1.5).toDouble();
          // Move the hue of each puff a little, so that cold and warm puffs
          // mix where cold and warm clouds meet.
          final hueChange = look.maxHueChange * (2 * random.nextDouble() - 1);
          yield _Puff(
            middle: middle,
            radius: radius,
            hue: hueAt(middle) + hueChange,
          );
        }
      }
    }
  }

  /// Raises the cells under [puff] that it is higher than.
  void _raise(_Puff puff) {
    final grid = heights.grid;
    // Toward the light along the sky, at the puff's middle.
    final toLight =
        (_look.lightSource - puff.middle * _look.lightSource.dot(puff.middle))
          ..normalize();
    // A cell away from a face's middle spans less angle, down to about 0.71
    // of [FaceGrid.cellAngle], so a puff covers up to 1.41 times as many
    // cells there.
    final reachInCells = puff.radius / grid.cellAngle * 1.5 + 1;
    for (final face in CubeFace.values) {
      final ahead = puff.middle.dot(face.normal);
      if (ahead < 0.25) continue;
      final (:x, :y) = grid.placeOn(face, puff.middle);
      final columns = _cellsWithin(x - reachInCells, x + reachInCells);
      final rows = _cellsWithin(y - reachInCells, y + reachInCells);
      if (columns == null || rows == null) continue;
      _raiseOn(face, puff, toLight: toLight, columns: columns, rows: rows);
    }
  }

  /// The cells across a face from [from] to [to], or null if none.
  ({int first, int last})? _cellsWithin(double from, double to) {
    final first = math.max(0, from.floor());
    final last = math.min(heights.grid.cellsAcrossFace - 1, to.ceil());
    return first <= last ? (first: first, last: last) : null;
  }

  void _raiseOn(
    CubeFace face,
    _Puff puff, {
    required Vector3 toLight,
    required ({int first, int last}) columns,
    required ({int first, int last}) rows,
  }) {
    final cosRadius = math.cos(puff.radius);
    final peakHeight = puff.radius / _look.maxRadius;
    final (sideWeight, frontWeight) = (
      math.sin(_look.lightAngle) / math.sin(puff.radius),
      math.cos(_look.lightAngle),
    );
    // A cell's direction is (normal + across * slopeX + along * slopeY) / its
    // length, so each dot product below is a sum of three.
    final (middleAhead, middleAcross, middleAlong) = (
      puff.middle.dot(face.normal),
      puff.middle.dot(face.across),
      puff.middle.dot(face.along),
    );
    final (lightAhead, lightAcross, lightAlong) = (
      toLight.dot(face.normal),
      toLight.dot(face.across),
      toLight.dot(face.along),
    );
    for (var row = rows.first; row <= rows.last; row++) {
      final slopeY = _slopes[row];
      var index = heights.grid.indexOf(face, x: columns.first, y: row);
      for (
        var column = columns.first;
        column <= columns.last;
        column++, index++
      ) {
        final slopeX = _slopes[column];
        final length = math.sqrt(1 + slopeX * slopeX + slopeY * slopeY);
        final cosine =
            (middleAhead + slopeX * middleAcross + slopeY * middleAlong) /
            length;
        if (cosine <= cosRadius) continue;
        // The square of the distance from the puff's middle, as a share of
        // its radius: 0 in the middle, 1 at the edge. With it, rise draws a
        // half sphere.
        final edgeShareSquared = (1 - cosine) / (1 - cosRadius);
        final rise = math.sqrt(1 - edgeShareSquared);
        if (peakHeight * rise <= heights.values[index]) continue;
        heights.values[index] = peakHeight * rise;
        hues.values[index] = puff.hue;
        final leanTowardLight =
            (lightAhead + slopeX * lightAcross + slopeY * lightAlong) / length;
        shades.values[index] =
            (leanTowardLight * sideWeight + rise * frontWeight).clamp(
              -1.0,
              1.0,
            );
      }
    }
  }
}
