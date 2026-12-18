import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/pixel_art/sky/cube_face.dart';

import '../../../matchers.dart';

void main() {
  test('each face faces its own middle', () {
    for (final face in CubeFace.values) {
      expect(CubeFace.facing(face.normal), face);
    }
  });

  test("each face's normal and two axes are at right angles", () {
    for (final face in CubeFace.values) {
      expect(face.normal.dot(face.across), nearlyEquals(0));
      expect(face.normal.dot(face.along), nearlyEquals(0));
      expect(face.across.dot(face.along), nearlyEquals(0));
    }
  });

  test('a direction at two angles on a face has those angles there', () {
    const angles = [-math.pi / 4, -0.5, 0.0, 0.3, math.pi / 4];
    for (final face in CubeFace.values) {
      for (final acrossAngle in angles) {
        for (final alongAngle in angles) {
          final direction = face.directionAt(
            acrossAngle: acrossAngle,
            alongAngle: alongAngle,
          );
          final (:across, :along) = face.anglesOf(direction);
          expect(across, nearlyEquals(acrossAngle));
          expect(along, nearlyEquals(alongAngle));
        }
      }
    }
  });
}
