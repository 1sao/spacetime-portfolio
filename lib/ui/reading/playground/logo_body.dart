import 'package:flutter/foundation.dart';
import 'package:forge2d/forge2d.dart';

import 'logo_outline.dart';
import 'surroundings.dart';
import 'tech_logos.dart';

/// A logo in the physics engine. Lengths are in logo heights.
class LogoBody {
  /// Drops the [logo] from behind the portrait, to the left or the right.
  LogoBody.drop(
    this._world,
    TechLogo logo, {
    required Vector2 from,
    required bool isToRight,
  }) : _body = _world.createBody(
         BodyDef(
           type: .dynamic,
           position: from,
           linearVelocity: Vector2(isToRight ? 2 : -2, 0),
           angularVelocity: isToRight ? 3 : -3,
         ),
       ) {
    for (final part in logo.convexParts) {
      _body.createFixture(
        FixtureDef(
          PolygonShape()..set([
            for (final (x, y) in part)
              Vector2(x - logo.artSize.width / 2, y - logo.artSize.height / 2) /
                  logo.artSize.height,
          ]),
          friction: Surroundings.friction,
          restitution: _bounciness,
        ),
      );
    }
    _passThrough(Obstacle.values.toSet());
  }

  static const _bounciness = 0.65;
  static const _pushedMass = 0.7;

  final World _world;
  final Body _body;
  MouseJoint? _grab;
  var _passedObstacles = <Obstacle>{};

  Vector2 get position => _body.position;
  double get angle => _body.angle;
  Vector2 get massCenter => _body.worldCenter;
  bool get isGrabbed => _grab != null;

  bool get isAwake => _body.isAwake;
  set isAwake(bool isAwake) => _body.setAwake(isAwake);

  set gravity(Vector2 gravity) => _body.gravityOverride = gravity;

  void moveDown(double distance) => _body
    ..setTransform(_body.position + Vector2(0, distance), _body.angle)
    ..setAwake(true);

  /// Every logo gets the same impulse, so light logos hop higher. The [speed]
  /// is what a logo of [_pushedMass] gets. Positive is down.
  void push(double speed) => _body.applyLinearImpulse(
    Vector2(0, speed * _pushedMass),
    point: _body.position,
  );

  void grab(Vector2 point, {required Surroundings surroundings}) {
    release();
    final grab = MouseJoint(
      MouseJointDef()
        ..bodyA = surroundings.body
        ..bodyB = _body
        // Without this, a grabbed logo goes through the walls.
        ..collideConnected = true
        ..target.setFrom(point)
        ..maxForce = 20 * _world.gravity.length * _body.mass
        ..frequencyHz = 6
        ..dampingRatio = 0.8,
    );
    _world.createJoint(grab);
    _grab = grab;
    _body
      // Without this, a logo that is pulled against a wall shakes and sticks.
      ..setSurface(friction: 0, bounciness: 0)
      ..setAwake(true);
  }

  void moveGrab(Vector2 point) => _grab?.setTarget(point);

  /// The logo flies on at the speed that it had in the hand.
  void release() {
    final grab = _grab;
    if (grab == null) return;
    _world.destroyJoint(grab);
    _grab = null;
    _body.setSurface(friction: Surroundings.friction, bounciness: _bounciness);
  }

  /// Makes the logo bounce off each obstacle that it does not overlap. A logo
  /// drops from behind the portrait, so at first it passes through.
  void collideWithObstaclesWhenClear(Surroundings surroundings) {
    if (_passedObstacles.isEmpty) return;
    _passThrough({
      for (final obstacle in _passedObstacles)
        if (surroundings.body.partsOf(obstacle).any((it) => overlaps(it.shape)))
          obstacle,
    });
  }

  /// Lets the logo stay where it is when the speech box opens over it.
  void passThroughSpeechBoxUntilClear(Surroundings surroundings) {
    _passThrough({..._passedObstacles, .speechBox});
    collideWithObstaclesWhenClear(surroundings);
  }

  void _passThrough(Set<Obstacle> obstacles) {
    if (setEquals(obstacles, _passedObstacles)) return;
    _passedObstacles = obstacles;
    final passedBits = obstacles.fold(0, (bits, it) => bits | it.categoryBit);
    for (final fixture in _body.fixtures) {
      fixture.filterData = Filter()..maskBits = ~passedBits;
    }
  }

  /// The [shape] is in the coordinates of the world.
  bool overlaps(Shape shape) => _body.fixtures.any(
    (part) => Collision().testOverlap(
      shape,
      0,
      part.shape,
      0,
      Transform.zero(),
      _body.transform,
      Distance(),
    ),
  );

  void remove() {
    release();
    _world.destroyBody(_body);
  }
}

extension on Body {
  void setSurface({required double friction, required double bounciness}) {
    for (final fixture in fixtures) {
      fixture
        ..friction = friction
        ..restitution = bounciness;
    }
    for (final contact in contacts) {
      contact
        ..resetFriction()
        ..resetRestitution();
    }
  }
}
