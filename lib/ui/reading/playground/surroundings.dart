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
      body.createFixtureFromShape(
        PolygonShape()..setAsBox(
          solid.width / 2,
          solid.height / 2,
          Vector2(solid.center.dx, solid.center.dy),
          0,
        ),
        friction: friction,
      );
    }
    for (final part in _area.obstacleParts) {
      body.createFixture(
        FixtureDef(
          PolygonShape()
            ..set([for (final corner in part) Vector2(corner.dx, corner.dy)]),
          friction: friction,
          filter: Filter()..categoryBits = obstacleBit,
        ),
      );
    }
  }

  static const friction = 0.5;

  /// The collision category of the obstacle.
  static const obstacleBit = 2;

  final World _world;
  final PlayArea _area;
  final List<Rect> _solids;
  final Body body;

  double get floor => _area.size.height;
  double get right => _area.size.width;

  Vector2 get dropPoint => Vector2(_area.dropPoint.dx, _area.dropPoint.dy);

  /// Whether the [point] is inside the text, a wall or the floor.
  bool contains(Vector2 point) =>
      _solids.any((it) => it.contains(Offset(point.x, point.y)));

  bool obstacleOverlaps(Body logo) => body.fixtures
      .where((it) => it.filterData.categoryBits == obstacleBit)
      .any(
        (part) => logo.fixtures.any(
          (logoPart) => Collision().testOverlap(
            part.shape,
            0,
            logoPart.shape,
            0,
            body.transform,
            logo.transform,
            Distance(),
          ),
        ),
      );

  void remove() => _world.destroyBody(body);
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
