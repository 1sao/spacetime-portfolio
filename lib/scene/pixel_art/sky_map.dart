import 'dart:math' as math;
import 'dart:typed_data';

import 'package:vector_math/vector_math_64.dart';

/// One number for each cell of the sky's lattice (`shaders/include/sky.glsl`):
/// the faces of a cube around the camera, each of [cells] by [cells].
class SkyMap {
  SkyMap(this.cells) : values = Float32List(6 * cells * cells);

  /// Across a face.
  final int cells;

  /// Face by face, and row by row in a face.
  final Float32List values;

  int indexOf(int face, int x, int y) => (face * cells + y) * cells + x;

  SkyMap map(double Function(double value) change) {
    final result = SkyMap(cells);
    for (var i = 0; i < values.length; i++) {
      result.values[i] = change(values[i]);
    }
    return result;
  }

  /// Each cell is the average of [factor] by [factor] of these.
  SkyMap shrunk(int factor) {
    final result = SkyMap(cells ~/ factor);
    final share = 1 / (factor * factor);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
          result.values[result.indexOf(face, x ~/ factor, y ~/ factor)] +=
              values[indexOf(face, x, y)] * share;
        }
      }
    }
    return result;
  }

  /// Each cell becomes the average of the nine cells that are [reach] apart.
  SkyMap blurred(int reach) {
    final result = SkyMap(cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
          var sum = 0.0;
          final index = indexOf(face, x, y);
          if (x >= reach &&
              y >= reach &&
              x < cells - reach &&
              y < cells - reach) {
            for (var down = -reach; down <= reach; down += reach) {
              final row = index + down * cells;
              sum += values[row - reach] + values[row] + values[row + reach];
            }
            result.values[index] = sum / 9;
            continue;
          }
          for (var i = 0; i < 9; i++) {
            sum +=
                values[_indexAcrossFaces(
                  face,
                  x + (i % 3 - 1) * reach,
                  y + (i ~/ 3 - 1) * reach,
                )];
          }
          result.values[index] = sum / 9;
        }
      }
    }
    return result;
  }

  /// The value at a place in cells from the face's corner, blended between the
  /// nearest four.
  double sampleAt(int face, double x, double y) {
    final left = (x - 0.5).floor();
    final top = (y - 0.5).floor();
    final (across, along) = (x - 0.5 - left, y - 0.5 - top);
    if (left >= 0 && top >= 0 && left < cells - 1 && top < cells - 1) {
      final index = indexOf(face, left, top);
      return (values[index] * (1 - across) + values[index + 1] * across) *
              (1 - along) +
          (values[index + cells] * (1 - across) +
                  values[index + cells + 1] * across) *
              along;
    }
    double at(int x, int y) => values[_indexAcrossFaces(face, x, y)];
    return (at(left, top) * (1 - across) + at(left + 1, top) * across) *
            (1 - along) +
        (at(left, top + 1) * (1 - across) + at(left + 1, top + 1) * across) *
            along;
  }

  /// The value that [share] of the cells are below.
  double quantile(double share) {
    final sorted = Float32List.fromList(values)..sort();
    return sorted[(share * (sorted.length - 1)).round()];
  }

  /// The values that each of [shares] of the cells are below, from about
  /// [_quantileSamples] of the cells, which is near enough and sorts much
  /// faster.
  List<double> quantilesAt(List<double> shares) {
    final stride = math.max(1, values.length ~/ _quantileSamples);
    final sorted = Float32List.fromList([
      for (var i = 0; i < values.length; i += stride) values[i],
    ])..sort();
    return [
      for (final share in shares) sorted[(share * (sorted.length - 1)).round()],
    ];
  }

  /// The direction through the middle of a cell, of length 1.
  Vector3 directionOf(int face, int x, int y) =>
      directionAt(face, x + 0.5, y + 0.5);

  /// The direction through a place in cells from the face's corner, of length
  /// 1.
  Vector3 directionAt(int face, double x, double y) {
    final (normal, across, along) = _faces[face];
    double slope(double place) =>
        math.tan((place - 0.5 * cells) * (math.pi / 2 / cells));
    return (normal + across * slope(x) + along * slope(y)).normalized();
  }

  /// The normal of a face, and the axes across and along it.
  static (Vector3 normal, Vector3 across, Vector3 along) axesOf(int face) =>
      _faces[face];

  static const _quantileSamples = 30000;

  /// The value in [direction], blended between the nearest four cells.
  double valueToward(Vector3 direction) {
    final (:face, :x, :y) = _placeOf(direction);
    return sampleAt(face, x, y);
  }

  /// Each cell becomes the smallest of the cells up to [reach] away.
  SkyMap smallestAround(int reach) => _extremesAround(reach, isLargest: false);

  /// Each cell becomes the largest of the cells up to [reach] away.
  SkyMap largestAround(int reach) => _extremesAround(reach, isLargest: true);

  SkyMap _extremesAround(int reach, {required bool isLargest}) {
    double extremeOf(double a, double b) =>
        isLargest ? math.max(a, b) : math.min(a, b);
    // Inside a face, first along each row, then down each column of those.
    final alongRows = Float32List(values.length);
    for (var row = 0; row < 6 * cells; row++) {
      for (var x = reach; x < cells - reach; x++) {
        final index = row * cells + x;
        var extreme = values[index];
        for (var across = -reach; across <= reach; across++) {
          extreme = extremeOf(extreme, values[index + across]);
        }
        alongRows[index] = extreme;
      }
    }
    final result = SkyMap(cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
          final index = indexOf(face, x, y);
          var extreme = values[index];
          if (x >= reach &&
              y >= reach &&
              x < cells - reach &&
              y < cells - reach) {
            for (var down = -reach; down <= reach; down++) {
              extreme = extremeOf(extreme, alongRows[index + down * cells]);
            }
          } else {
            for (var down = -reach; down <= reach; down++) {
              for (var across = -reach; across <= reach; across++) {
                extreme = extremeOf(
                  extreme,
                  values[_indexAcrossFaces(face, x + across, y + down)],
                );
              }
            }
          }
          result.values[index] = extreme;
        }
      }
    }
    return result;
  }

  /// A cell past the face's edge is on the next face, so that a blur leaves no
  /// seam.
  int _indexAcrossFaces(int face, int x, int y) {
    if (x >= 0 && y >= 0 && x < cells && y < cells) return indexOf(face, x, y);
    final place = _placeOf(directionOf(face, x, y));
    return indexOf(
      place.face,
      place.x.floor().clamp(0, cells - 1),
      place.y.floor().clamp(0, cells - 1),
    );
  }

  /// The face that [direction] meets, and where, in cells from its corner.
  ({int face, double x, double y}) _placeOf(Vector3 direction) {
    final size = direction.clone()..absolute();
    final face = size.x >= size.y && size.x >= size.z
        ? (direction.x > 0 ? 0 : 1)
        : size.y >= size.z
        ? (direction.y > 0 ? 2 : 3)
        : (direction.z > 0 ? 4 : 5);
    final (normal, across, along) = _faces[face];
    double place(Vector3 axis) =>
        math.atan(direction.dot(axis) / direction.dot(normal)) /
            (math.pi / 2 / cells) +
        0.5 * cells;
    return (face: face, x: place(across), y: place(along));
  }
}

/// `faceBasis` in `shaders/include/sky.glsl`: each face's normal, across and
/// along.
final _faces = <(Vector3, Vector3, Vector3)>[
  (Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)),
  (Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)),
  (Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)),
  (Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)),
  (Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 1, 0)),
  (Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 1, 0)),
];
