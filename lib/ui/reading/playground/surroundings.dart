import 'dart:ui';

import 'package:forge2d/forge2d.dart';

import 'play_area.dart';

/// Everything in the [PlayArea] that the logos bounce off, in the physics
/// engine. Lengths are in logo heights.
///
/// A gap in the floor is as deep as a logo is high. Keep it narrower than a
/// logo's height divided by 1.3. In a wider gap, some logos sink to its bottom.
class Surroundings {
  Surroundings(this._world, this._area)
    : _solids = _area._solids,
      body = _world.createBody(BodyDef()) {
    for (final solid in _solids) {
      body.createFixtureFromShape(solid.toShape(), friction: friction);
    }
    for (final part in _area.obstacleParts) {
      body.createFixture(
        FixtureDef(
          PolygonShape()..set([for (final corner in part) corner.toVector2()]),
          friction: friction,
          filter: Filter()..categoryBits = Obstacle.portrait.categoryBit,
        ),
      );
    }
  }

  static const friction = 0.5;

  final World _world;
  final PlayArea _area;
  final List<Rect> _solids;
  final Body body;

  double get floor => _area.size.height;
  double get right => _area.size.width;

  Vector2 get dropPoint => _area.dropPoint.toVector2();

  /// Whether the [point] is inside the text, a wall or the floor.
  bool contains(Vector2 point) =>
      _solids.any((it) => it.contains(point.toOffset()));

  set speechBox(Rect? box) {
    body.partsOf(.speechBox).toList().forEach(body.destroyFixture);
    if (box == null) return;
    body.createFixture(
      FixtureDef(
        box.toShape(),
        friction: friction,
        filter: Filter()..categoryBits = Obstacle.speechBox.categoryBit,
      ),
    );
  }

  void remove() => _world.destroyBody(body);
}

/// Something that a logo can lie behind. The logo passes through the obstacle
/// until the two do not overlap, and then bounces off it.
enum Obstacle {
  portrait(categoryBit: 2),
  speechBox(categoryBit: 4);

  const Obstacle({required this.categoryBit});

  /// The physics engine's collision category.
  final int categoryBit;
}

extension ObstacleParts on Body {
  Iterable<Fixture> partsOf(Obstacle obstacle) => fixtures.where(
    (it) => it.filterData.categoryBits == obstacle.categoryBit,
  );
}

extension OffsetVector on Offset {
  Vector2 toVector2() => Vector2(dx, dy);
}

extension VectorOffset on Vector2 {
  Offset toOffset() => Offset(x, y);
}

extension RectShape on Rect {
  PolygonShape toShape() =>
      PolygonShape()..setAsBox(width / 2, height / 2, center.toVector2(), 0);
}

extension on PlayArea {
  /// The walls, the floor and the text.
  List<Rect> get _solids {
    final box = Offset.zero & size;
    // Make the walls and the floor thick. A hard throw can push a logo through
    // a thin line, and a logo in a gap can turn its way around one.
    final outside = box.inflate(10);
    return [
      .fromLTRB(outside.left, outside.top, box.left, outside.bottom),
      .fromLTRB(box.right, outside.top, outside.right, outside.bottom),
      .fromLTRB(outside.left, outside.top, outside.right, box.top),
      .fromLTRB(
        box.left + floorGapWidth,
        box.bottom,
        box.right - floorGapWidth,
        outside.bottom,
      ),
      // Close the gaps below. Without this, a hard pull can squeeze a logo
      // through.
      .fromLTRB(outside.left, box.bottom + 1, outside.right, outside.bottom),
      ...textLines,
    ];
  }
}
