import 'dart:math' as math;
import 'dart:typed_data';

import 'package:vector_math/vector_math_64.dart';

import 'star_nest.dart';

/// The stars of [StarNest], each with its own place, color and size.
class StarCatalog {
  const StarCatalog._(this.stars, this.groups);

  const StarCatalog.empty() : this._(const [], const []);

  factory StarCatalog.of(StarNest nest) {
    final found = _find(nest)..sort((a, b) => b.strength.compareTo(a.strength));
    final stars = <CatalogStar>[];
    final members = [
      for (var group = 0; group < 6 * _groups * _groups; group++) <int>[],
    ];
    for (final (index, star) in found.take(_maxCount).indexed) {
      final (:face, :x, :y, strength: _, :warmth, :isWide) = star;
      stars.add(
        CatalogStar(
          direction: nest.light.directionOf(face, x, y),
          color: switch (warmth) {
            > 0.26 => StarColor.red,
            > 0.08 => StarColor.orange,
            > -0.08 => StarColor.white,
            _ => StarColor.blue,
          },
          isWide: isWide,
          // Far from the place of its neighbors in the list, so that the stars
          // do not twinkle in groups.
          phase: index * 7919 % 997,
        ),
      );
      final (column, row) = (
        x * _groups ~/ nest.cells,
        y * _groups ~/ nest.cells,
      );
      members[(face * _groups + row) * _groups + column].add(index);
    }
    return StarCatalog._(stars, [
      for (final indices in members)
        if (indices.isNotEmpty) StarGroup._of(indices, stars),
    ]);
  }

  /// The groups across a face.
  static const _groups = 6;

  static const _maxCount = 16000;

  /// Between a star and the cloud around it.
  static const _minContrast = 0.16;

  /// The brightest first.
  final List<CatalogStar> stars;

  final List<StarGroup> groups;

  /// Every cell that is brighter than the 24 around it, if it stands out from
  /// the cloud.
  static List<_FoundStar> _find(StarNest nest) {
    final light = nest.light;
    final values = light.values;
    final cells = nest.cells;
    final found = <_FoundStar>[];
    for (var face = 0; face < 6; face++) {
      for (var y = 3; y < cells - 3; y++) {
        final row = light.indexOf(face, 0, y);
        for (var index = row + 3; index < row + cells - 3; index++) {
          final peak = values[index];
          if (peak <= values[index + 1] ||
              peak < values[index - 1] ||
              peak <= values[index + cells] ||
              peak < values[index - cells] ||
              !_isBrightest(values, index, cells)) {
            continue;
          }
          final cloud = _cloudAround(values, index, cells);
          final contrast = peak - cloud;
          if (contrast < _minContrast) continue;

          final x = index - row;
          var (sum, warmth, colored) = (0.0, 0.0, 0.0);
          for (var down = -2; down <= 2; down++) {
            for (var right = -2; right <= 2; right++) {
              final value = values[index + down * cells + right];
              if (value <= cloud) continue;
              sum += value - cloud;
              final (:red, :blue) = nest.colorAt(face, x + right, y + down);
              // A cell that is too bright for the image has lost its color.
              if (red > 1.9 || blue > 1.9) continue;
              warmth += red - blue;
              colored += value;
            }
          }
          found.add((
            face: face,
            x: x,
            y: y,
            // A wide faint lump is a part of the cloud, not a star.
            strength: math.min(sum, 4 * contrast),
            warmth: colored == 0 ? 0 : warmth / colored,
            isWide: sum > 8 * contrast,
          ));
        }
      }
    }
    return found;
  }

  /// The average light of the ring that is 3 cells from [index], without its
  /// brighter cells, which can have the star's glow.
  static double _cloudAround(Float32List values, int index, int cells) {
    var average = 0.0;
    for (var i = -3; i < 3; i++) {
      average +=
          values[index + i - 3 * cells] +
          values[index + 3 + i * cells] +
          values[index - i + 3 * cells] +
          values[index - 3 - i * cells];
    }
    average /= 24;
    var (sum, count) = (0.0, 0);
    void add(double value) {
      if (value > average) return;
      sum += value;
      count++;
    }

    for (var i = -3; i < 3; i++) {
      add(values[index + i - 3 * cells]);
      add(values[index + 3 + i * cells]);
      add(values[index - i + 3 * cells]);
      add(values[index - 3 - i * cells]);
    }
    return count == 0 ? average : sum / count;
  }

  static bool _isBrightest(Float32List values, int index, int cells) {
    final peak = values[index];
    for (var y = -2; y <= 2; y++) {
      for (var x = -2; x <= 2; x++) {
        if (values[index + y * cells + x] > peak) return false;
      }
    }
    return true;
  }
}

typedef _FoundStar = ({
  int face,
  int x,
  int y,
  double strength,
  double warmth,
  bool isWide,
});

class CatalogStar {
  const CatalogStar({
    required this.direction,
    required this.color,
    required this.isWide,
    required this.phase,
  });

  /// Of length 1, from any camera: the sky is infinitely far.
  final Vector3 direction;

  final StarColor color;

  /// Has a wide glow.
  final bool isWide;

  /// A number that makes this star twinkle at its own moments.
  final int phase;
}

enum StarColor { red, orange, white, blue }

/// Stars that are near each other, so that one test can skip them all.
class StarGroup {
  const StarGroup._(this.direction, this.reach, this.indices);

  factory StarGroup._of(List<int> indices, List<CatalogStar> stars) {
    final direction = Vector3.zero();
    for (final index in indices) {
      direction.add(stars[index].direction);
    }
    direction.normalize();
    return StarGroup._(
      direction,
      [
        for (final index in indices)
          math.acos(direction.dot(stars[index].direction).clamp(-1.0, 1.0)),
      ].reduce(math.max),
      indices,
    );
  }

  final Vector3 direction;

  /// The angle from [direction] to the farthest star, in rad.
  final double reach;

  /// In [StarCatalog.stars], the brightest first.
  final List<int> indices;
}
