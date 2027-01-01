import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart';
import 'package:spacetime_portfolio/ui/reading/playground/logo_hop.dart';

void main() {
  test('a logo on the floor hops when another one falls on it', () {
    final world = World(Vector2(0, 30))..setContactListener(LogoHop());
    Body createSquare(BodyType type, {required double y, double size = 1}) =>
        world.createBody(BodyDef(type: type, position: Vector2(0, y)))
          ..createFixtureFromShape(
            PolygonShape()..setAsBoxXY(size / 2, size / 2),
            restitution: 0.8,
          );

    createSquare(.static, y: 5, size: 10);
    final floorLogo = createSquare(.dynamic, y: -0.5);
    createSquare(.dynamic, y: -4);

    var highest = 0.0;
    for (var time = 0.0; time < 2; time += 1 / 60) {
      world.stepDt(1 / 60);
      highest = math.max(highest, -0.5 - floorLogo.position.y);
    }
    expect(highest, greaterThan(0.2));
  });
}
