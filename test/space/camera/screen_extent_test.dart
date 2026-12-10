import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/camera/camera.dart';
import 'package:spacetime_portfolio/space/camera/screen_extent.dart';
import 'package:vector_math/vector_math_64.dart';

void main() {
  const screen = Screen(width: 800, height: 600);
  final camera = Camera.lookingAt(
    Vector3.zero(),
    from: Vector3(0, 3, 20),
    focalLength: 500,
  );

  test('a sphere stays in its bounding circle, also far off the view axis', () {
    const radius = 3.0;
    for (final center in [Vector3.zero(), Vector3(10, 4, 8)]) {
      final middle = camera.project(center, screen)!;
      final bound = camera.boundingRadius(center, radius)!;
      for (var x = -1.0; x <= 1; x += 0.25) {
        for (var y = -1.0; y <= 1; y += 0.25) {
          for (var z = -1.0; z <= 1; z += 0.25) {
            final direction = Vector3(x, y, z);
            if (direction.length == 0) continue;
            final point = center + direction.normalized() * radius;
            expect(
              camera.project(point, screen)!.distanceTo(middle),
              lessThanOrEqualTo(bound),
            );
          }
        }
      }
    }
  });

  test('a sphere that the camera is in has no bounding circle', () {
    expect(camera.boundingRadius(camera.position, 1), isNull);
  });
}
