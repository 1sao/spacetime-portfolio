import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/camera/camera.dart';
import 'package:spacetime_portfolio/space/camera/direction_and_distance.dart';
import 'package:vector_math/vector_math_64.dart';

import '../../matchers.dart';

void main() {
  test('the camera clamps the elevation, so the camera never looks straight up '
      'or down and never goes over the top', () {
    for (final elevation in [math.pi / 2, 2.0, -math.pi / 2, -2.0]) {
      final target = Vector3(1, 2, 3);
      final camera = Camera(
        target: target,
        fromTarget: DirectionAndDistance(
          azimuth: 0.3,
          elevation: elevation,
          distance: 10,
        ),
        focalLength: 500,
      );
      final reason = 'elevation $elevation';
      expect(camera.fromTarget.elevation.abs(), maxElevation, reason: reason);
      // Without the clamp, the camera goes over the top of the target, and
      // the azimuth seen from the target is a half turn off.
      final seen = DirectionAndDistance.of(camera.position - target);
      expect(
        seen.azimuth,
        nearlyEquals(camera.fromTarget.azimuth),
        reason: reason,
      );
      expect(
        seen.elevation,
        nearlyEquals(camera.fromTarget.elevation),
        reason: reason,
      );
    }
  });

  test('rayThrough points back at where project puts a point, at any roll '
      'and screen point', () {
    const screen = Screen(width: 400, height: 250);
    final points = [Vector3(3, 1, -2), Vector3(-6, 4, 1), Vector3(2, -5, 5)];
    for (final roll in [0.0, 0.6, math.pi / 2, -2.0]) {
      final camera = Camera(
        target: Vector3(0, 1, 0),
        fromTarget: DirectionAndDistance.of(Vector3(8, 3, 20)),
        focalLength: 320,
        screenPoint: Vector2(0.3, 0.6),
        roll: roll,
      );
      for (final point in points) {
        final pixel = camera.project(point, screen)!;
        final toPoint = (point - camera.position).normalized();
        final ray = camera.rayThrough(pixel, screen);
        expect(ray.distanceTo(toPoint), nearlyEquals(0), reason: 'roll $roll');
      }
    }
  });

  test('a roll of π/2 moves a point left of the target to above it', () {
    const screen = Screen(width: 400, height: 400);
    Camera cameraWith({required double roll}) => Camera(
      target: Vector3.zero(),
      fromTarget: const DirectionAndDistance(
        azimuth: 0,
        elevation: 0,
        distance: 10,
      ),
      focalLength: 400,
      roll: roll,
    );
    final left = Vector3(-1, 0, 0);
    final level = cameraWith(roll: 0);
    final rolled = cameraWith(roll: math.pi / 2);
    final middle = level.targetPixel(screen);
    expect(level.project(left, screen)!.x, lessThan(middle.x));
    final shown = rolled.project(left, screen)!;
    expect(shown.x, nearlyEquals(middle.x));
    expect(shown.y, lessThan(middle.y));
  });

  Camera cameraWith({required double roll}) => Camera(
    target: Vector3(1, 2, 3),
    fromTarget: const DirectionAndDistance(
      azimuth: 0.7,
      elevation: 0.2,
      distance: 20,
    ),
    focalLength: 500,
    screenPoint: Vector2(0.3, 0.36),
    roll: roll,
  );

  test('turnedUp leaves the camera where it is, and moves its target '
      'straight down the screen by the pixels asked', () {
    const screen = Screen(width: 400, height: 800);
    for (final roll in [0.0, math.pi / 2]) {
      final camera = cameraWith(roll: roll);
      final turned = camera.turnedUp(camera.angleToMoveTargetBy(900));
      final moved =
          turned.project(camera.target, screen)! - camera.targetPixel(screen);
      final reason = 'roll $roll';
      expect(
        turned.position.distanceTo(camera.position),
        nearlyEquals(0),
        reason: reason,
      );
      expect(moved.x, nearlyEquals(0), reason: reason);
      expect(moved.y, nearlyEquals(900), reason: reason);
    }
  });

  test('the camera that turnedUp gives has the axes of one made from its '
      'target, direction and roll', () {
    for (final roll in [0.0, 0.6, math.pi / 2, -2.0]) {
      final turned = cameraWith(roll: roll).turnedUp(0.8);
      final made = Camera(
        target: turned.target,
        fromTarget: turned.fromTarget,
        focalLength: turned.focalLength,
        roll: turned.roll,
      );
      for (final (axis, madeAxis) in [
        (turned.position, made.position),
        (turned.forward, made.forward),
        (turned.right, made.right),
        (turned.up, made.up),
      ]) {
        expect(
          axis.distanceTo(madeAxis),
          nearlyEquals(0),
          reason: 'roll $roll',
        );
      }
    }
  });

  test('rolledBy adds to the roll and keeps the target on its pixel', () {
    const screen = Screen(width: 400, height: 800);
    final camera = cameraWith(roll: 0.3);
    final rolled = camera.rolledBy(0.5);
    expect(rolled.roll, nearlyEquals(0.8));
    expect(
      rolled.position.distanceTo(camera.position),
      nearlyEquals(0),
    );
    expect(
      rolled.project(camera.target, screen)!.distanceTo(
        camera.targetPixel(screen),
      ),
      nearlyEquals(0),
    );
  });

  test("dollyZoomedBy keeps a point at the target's depth on its pixel, and "
      'moves a farther point away from the target', () {
    const screen = Screen(width: 400, height: 800);
    final camera = cameraWith(roll: 0.6);
    final zoomed = camera.dollyZoomedBy(3);
    final atTargetDepth = camera.target + camera.right * 2 + camera.up;
    final far = camera.target + camera.forward * 40 + camera.right * 2;
    expect(
      zoomed.position.distanceTo(camera.target),
      nearlyEquals(3 * camera.fromTarget.distance),
    );
    expect(
      zoomed.project(atTargetDepth, screen)!.distanceTo(
        camera.project(atTargetDepth, screen)!,
      ),
      nearlyEquals(0),
    );
    final targetPixel = camera.targetPixel(screen);
    expect(
      zoomed.project(far, screen)!.distanceTo(targetPixel),
      greaterThan(camera.project(far, screen)!.distanceTo(targetPixel)),
    );
  });
}
