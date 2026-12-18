import 'dart:math' as math;
import 'dart:typed_data';

import 'package:vector_math/vector_math_64.dart' show Vector3;

import 'cube_face.dart';

/// The faces of the cube around the camera, each cut into [cellsAcrossFace]
/// by [cellsAcrossFace] cells of equal angle. Mirrors the cells of
/// `shaders/include/sky/sky_image.glsl`.
///
/// A place on a face is counted in cells across and along it, from the
/// face's corner at -pi/4 on both angles. The middle of the cell in column x
/// and row y is at x + 0.5 and y + 0.5.
class FaceGrid {
  const FaceGrid({required this.cellsAcrossFace});

  final int cellsAcrossFace;

  int get cellCount =>
      CubeFace.values.length * cellsAcrossFace * cellsAcrossFace;

  /// The index of the cell in column [x] and row [y] of [face], in a list of
  /// all cells, face by face and row by row in a face.
  int indexOf(CubeFace face, {required int x, required int y}) =>
      (face.index * cellsAcrossFace + y) * cellsAcrossFace + x;

  /// The face that [direction] goes through, and the place on it.
  ({CubeFace face, double x, double y}) placeOf(Vector3 direction) {
    final face = CubeFace.facing(direction);
    final (:x, :y) = placeOn(face, direction);
    return (face: face, x: x, y: y);
  }

  /// The place on [face] that [direction] goes through. For a direction
  /// through another face, the place is past this face's edge.
  ({double x, double y}) placeOn(CubeFace face, Vector3 direction) {
    final angles = face.anglesOf(direction);
    return (x: placeOfAngle(angles.across), y: placeOfAngle(angles.along));
  }

  /// The direction through a place on [face], of length 1.
  Vector3 directionAt(CubeFace face, {required double x, required double y}) =>
      face.directionAt(
        acrossAngle: angleOfPlace(x),
        alongAngle: angleOfPlace(y),
      );

  /// The place across or along a face at [angle] from its middle.
  double placeOfAngle(double angle) =>
      angle / cellAngle + 0.5 * cellsAcrossFace;

  /// The angle from a face's middle to [place] across or along it.
  double angleOfPlace(double place) =>
      (place - 0.5 * cellsAcrossFace) * cellAngle;

  /// The angle that a cell spans across a face's middle.
  double get cellAngle => math.pi / 2 / cellsAcrossFace;

  /// For each column, or row, the tangent of the angle from a face's middle to
  /// the cells' middles: how far the cells' directions lean across the face.
  List<double> get cellMiddleSlopes => [
    for (var cell = 0; cell < cellsAcrossFace; cell++)
      math.tan(angleOfPlace(cell + 0.5)),
  ];
}

/// A cell of a [FaceGrid], as [SkyMap.forEachCell] passes it.
///
/// One object moves from cell to cell. Keep a cell's face, x, y or index, not
/// the cell: after the call that gets it, it is another cell. One object for
/// all cells makes a load over millions of cells faster.
class SkyCell {
  SkyCell._(this.grid);

  final FaceGrid grid;

  CubeFace get face => _face;
  CubeFace _face = CubeFace.right;

  int get x => _x;
  int _x = 0;

  int get y => _y;
  int _y = 0;

  /// In [SkyMap.values].
  int get index => _index;
  int _index = 0;

  /// The direction through the cell's middle, of length 1.
  Vector3 get direction => grid.directionAt(face, x: x + 0.5, y: y + 0.5);
}

/// One number for each cell of a [FaceGrid].
class SkyMap {
  SkyMap(this.grid) : values = Float32List(grid.cellCount);

  /// Each cell has [valueOfCell] that cell.
  factory SkyMap.generate(
    FaceGrid grid, {
    required double Function(SkyCell cell) valueOfCell,
  }) {
    final map = SkyMap(grid);
    map.forEachCell((cell) => map.values[cell.index] = valueOfCell(cell));
    return map;
  }

  /// Each cell has [valueToward] the direction through its middle.
  factory SkyMap.toward(
    FaceGrid grid, {
    required double Function(Vector3 direction) valueToward,
  }) {
    // Loop over the cells by index, not with [SkyMap.generate]. A cell
    // object for each cell makes the load slower.
    final map = SkyMap(grid);
    final across = grid.cellsAcrossFace;
    var index = 0;
    for (final face in CubeFace.values) {
      for (var y = 0; y < across; y++) {
        for (var x = 0; x < across; x++) {
          map.values[index++] = valueToward(
            grid.directionAt(face, x: x + 0.5, y: y + 0.5),
          );
        }
      }
    }
    return map;
  }

  final FaceGrid grid;

  /// In the order of [FaceGrid.indexOf].
  final Float32List values;

  double operator [](SkyCell cell) {
    assert(cell.grid.cellsAcrossFace == grid.cellsAcrossFace);
    return values[cell.index];
  }

  void operator []=(SkyCell cell, double value) {
    assert(cell.grid.cellsAcrossFace == grid.cellsAcrossFace);
    values[cell.index] = value;
  }

  /// Calls [action] on each cell, face by face and row by row.
  void forEachCell(void Function(SkyCell cell) action) {
    final across = grid.cellsAcrossFace;
    final cell = SkyCell._(grid);
    for (final face in CubeFace.values) {
      cell._face = face;
      for (var y = 0; y < across; y++) {
        cell._y = y;
        for (var x = 0; x < across; x++) {
          cell
            .._x = x
            .._index = grid.indexOf(face, x: x, y: y);
          action(cell);
        }
      }
    }
  }

  /// The value in [direction], blended between the nearest four cells.
  double valueToward(Vector3 direction) {
    final (:face, :x, :y) = grid.placeOf(direction);
    return valueAt(face, x: x, y: y);
  }

  /// The value at the middle of [cell], a cell of a grid that is a whole
  /// number of times as fine, blended between the nearest four cells.
  double valueAtMiddleOf(SkyCell cell) {
    final factor = cell.grid.cellsAcrossFace ~/ grid.cellsAcrossFace;
    assert(factor * grid.cellsAcrossFace == cell.grid.cellsAcrossFace);
    return valueAt(
      cell.face,
      x: (cell.x + 0.5) / factor,
      y: (cell.y + 0.5) / factor,
    );
  }

  /// The value at a place on [face], blended between the nearest four cells.
  double valueAt(CubeFace face, {required double x, required double y}) {
    final across = grid.cellsAcrossFace;
    final (left, top) = ((x - 0.5).floor(), (y - 0.5).floor());
    final (rightShare, downShare) = (x - 0.5 - left, y - 0.5 - top);
    final isAwayFromEdges =
        left >= 0 && top >= 0 && left < across - 1 && top < across - 1;
    if (isAwayFromEdges) {
      final index = grid.indexOf(face, x: left, y: top);
      return _blend(
        values[index],
        values[index + 1],
        values[index + across],
        values[index + across + 1],
        rightShare: rightShare,
        downShare: downShare,
      );
    }
    return _blend(
      _valueAcrossEdges(face, left, top),
      _valueAcrossEdges(face, left + 1, top),
      _valueAcrossEdges(face, left, top + 1),
      _valueAcrossEdges(face, left + 1, top + 1),
      rightShare: rightShare,
      downShare: downShare,
    );
  }

  /// Four values in a square, blended at [rightShare] of the way across it
  /// and [downShare] of the way down, each from 0 to 1.
  static double _blend(
    double topLeft,
    double topRight,
    double bottomLeft,
    double bottomRight, {
    required double rightShare,
    required double downShare,
  }) =>
      (topLeft * (1 - rightShare) + topRight * rightShare) * (1 - downShare) +
      (bottomLeft * (1 - rightShare) + bottomRight * rightShare) * downShare;

  SkyMap map(double Function(double value) change) {
    final result = SkyMap(grid);
    for (var i = 0; i < values.length; i++) {
      result.values[i] = change(values[i]);
    }
    return result;
  }

  /// Each cell is the average of the [factor] by [factor] cells of this map
  /// that it covers.
  SkyMap shrunk({required int factor}) {
    assert(grid.cellsAcrossFace % factor == 0);
    final result = SkyMap(
      FaceGrid(cellsAcrossFace: grid.cellsAcrossFace ~/ factor),
    );
    final share = 1 / (factor * factor);
    forEachCell((cell) {
      final coarse = result.grid.indexOf(
        cell.face,
        x: cell.x ~/ factor,
        y: cell.y ~/ factor,
      );
      result.values[coarse] += values[cell.index] * share;
    });
    return result;
  }

  /// Each cell becomes the average of itself and the eight cells around it
  /// that are [reach] apart.
  SkyMap blurred({required int reach}) {
    final across = grid.cellsAcrossFace;
    final result = SkyMap(grid);
    for (final face in CubeFace.values) {
      for (var y = 0; y < across; y++) {
        for (var x = 0; x < across; x++) {
          final index = grid.indexOf(face, x: x, y: y);
          var sum = 0.0;
          final isAwayFromEdges =
              x >= reach &&
              y >= reach &&
              x < across - reach &&
              y < across - reach;
          if (isAwayFromEdges) {
            for (var down = -reach; down <= reach; down += reach) {
              final row = index + down * across;
              sum += values[row - reach] + values[row] + values[row + reach];
            }
          } else {
            for (var i = 0; i < 9; i++) {
              sum += _valueAcrossEdges(
                face,
                x + (i % 3 - 1) * reach,
                y + (i ~/ 3 - 1) * reach,
              );
            }
          }
          result.values[index] = sum / 9;
        }
      }
    }
    return result;
  }

  /// The value that [share] of the cells are below.
  double quantile(double share) {
    final sorted = Float32List.fromList(values)..sort();
    return sorted[(share * (sorted.length - 1)).round()];
  }

  /// The values that each of [shares] of the cells are below, measured on
  /// about [_quantileSamples] of the cells, which is near enough and sorts
  /// much faster.
  List<double> quantilesAt(List<double> shares) {
    final stride = math.max(1, values.length ~/ _quantileSamples);
    final sorted = Float32List.fromList([
      for (var i = 0; i < values.length; i += stride) values[i],
    ])..sort();
    return [
      for (final share in shares) sorted[(share * (sorted.length - 1)).round()],
    ];
  }

  static const _quantileSamples = 30000;

  /// The value of the cell in column [x] and row [y] of [face]. Past an edge
  /// of [face], read the cell on the face that the cell's direction goes
  /// through. Without this, a blend or a blur shows a seam at each edge.
  double _valueAcrossEdges(CubeFace face, int x, int y) {
    final across = grid.cellsAcrossFace;
    if (x >= 0 && y >= 0 && x < across && y < across) {
      return values[grid.indexOf(face, x: x, y: y)];
    }
    final place = grid.placeOf(grid.directionAt(face, x: x + 0.5, y: y + 0.5));
    return values[grid.indexOf(
      place.face,
      x: place.x.floor().clamp(0, across - 1),
      y: place.y.floor().clamp(0, across - 1),
    )];
  }
}
