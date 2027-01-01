import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart';
import 'package:spacetime_portfolio/ui/reading/playground/hole_pull.dart';

void main() {
  test('the pull on a logo at the edge does not depend on how far the hole '
      'is', () {
    final pulls = [
      for (final edgeToHole in [3.0, 5.0, 8.0])
        // Put the logo at the edge, so that it is as far from the hole as the
        // edge is.
        holePull(Vector2(edgeToHole, 0), edgeToHole: edgeToHole).x,
    ];
    expect(pulls.first, greaterThan(0));
    expect(pulls, everyElement(closeTo(pulls.first, 1e-6)));
  });

  test('a hole behind the play area does not pull', () {
    expect(holePull(Vector2(2, 0), edgeToHole: -3), Vector2.zero());
  });
}
