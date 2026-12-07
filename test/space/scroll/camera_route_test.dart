import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/camera/camera.dart';
import 'package:spacetime_portfolio/space/camera/direction_and_distance.dart';
import 'package:spacetime_portfolio/space/scroll/camera_route.dart';
import 'package:vector_math/vector_math_64.dart';

import '../../matchers.dart';
import '../station/stations.dart';

void main() {
  test("a route around the hole stays between its ends' distances from the "
      'hole, and starts and ends at its ends', () {
    const route = CameraRoute.aroundTheHole();
    for (var i = 0; i < 300; i++) {
      final from = _randomPointBetween(3, 40);
      final to = _randomPointBetween(3, 40);
      final nearer = math.min(from.length, to.length);
      final farther = math.max(from.length, to.length);
      for (final fraction in _fractions) {
        final distance = route.positionAt(from, to, fraction).length;
        expect(distance, atLeastNearly(nearer));
        expect(distance, atMostNearly(farther));
      }
      expect(route.positionAt(from, to, 0).distanceTo(from), nearlyEquals(0));
      expect(route.positionAt(from, to, 1).distanceTo(to), nearlyEquals(0));
    }
  });

  test('a route around the hole turns the short way around', () {
    const route = CameraRoute.aroundTheHole();
    final from = const DirectionAndDistance(
      azimuth: 3,
      elevation: 0,
      distance: 20,
    ).toVector3();
    final to = const DirectionAndDistance(
      azimuth: -3,
      elevation: 0,
      distance: 20,
    ).toVector3();
    final middle = DirectionAndDistance.of(route.positionAt(from, to, 0.5));
    expect(middle.azimuth.abs(), nearlyEquals(math.pi));
  });

  test('a flight keeps the hole no farther from the look than at its ends, '
      'at every orbit phase', () {
    double holeAngleOf(Camera camera) =>
        _angleBetween(camera.forward, -camera.position);
    for (final (:reason, :camera, previous: _, :from, :to)
        in _flightCamerasAtEveryOrbitPhase()) {
      expect(
        holeAngleOf(camera),
        atMostNearly(math.max(holeAngleOf(from), holeAngleOf(to))),
        reason: reason,
      );
    }
  });

  test('a flight turns the camera without a jump, at every orbit phase', () {
    for (final (:reason, :camera, :previous, from: _, to: _)
        in _flightCamerasAtEveryOrbitPhase()) {
      expect(
        _angleBetween(camera.forward, previous.forward),
        lessThan(0.05),
        reason: reason,
      );
    }
  });

  test('a flight keeps the camera clear of the elevation clamp, at every '
      'orbit phase', () {
    for (final (:reason, :camera, previous: _, from: _, to: _)
        in _flightCamerasAtEveryOrbitPhase()) {
      expect(
        camera.fromTarget.elevation.abs(),
        lessThan(maxElevation),
        reason: reason,
      );
    }
  });
}

final _random = math.Random(7);

Vector3 _randomPointBetween(double near, double far) {
  final direction = Vector3(
    _random.nextDouble() * 2 - 1,
    _random.nextDouble() * 2 - 1,
    _random.nextDouble() * 2 - 1,
  ).normalized();
  return direction * (near + _random.nextDouble() * (far - near));
}

final _fractions = [for (var i = 0; i <= 200; i++) i / 200];

double _angleBetween(Vector3 a, Vector3 b) =>
    math.acos(a.normalized().dot(b.normalized()).clamp(-1.0, 1.0));

/// Cameras along the flight between each two neighboring stations, at many
/// orbit times. Each comes with the camera one step earlier, the flight's
/// end cameras, and a reason for a failed check.
Iterable<
  ({String reason, Camera camera, Camera previous, Camera from, Camera to})
>
_flightCamerasAtEveryOrbitPhase() sync* {
  final stations = wideWindowStations();
  for (var orbitTime = 0.0; orbitTime < 40; orbitTime += 0.5) {
    for (var station = 0; station + 1 < stations.length; station++) {
      final from = stations[station].cameraAt(orbitTime);
      final to = stations[station + 1].cameraAt(orbitTime);
      var previous = from;
      for (var fraction = 0.0; fraction <= 1; fraction += 0.005) {
        final camera = mixCameras(
          from,
          to,
          fraction,
          const CameraRoute.aroundTheHole(),
          fromAtDeparture: from,
          toAtDeparture: to,
        );
        yield (
          reason: 'station $station at $orbitTime, $fraction',
          camera: camera,
          previous: previous,
          from: from,
          to: to,
        );
        previous = camera;
      }
    }
  }
}
