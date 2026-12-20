import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/camera/camera.dart';
import 'package:spacetime_portfolio/space/scroll/arrival.dart';
import 'package:spacetime_portfolio/space/scroll/dolly_zoom_arrival.dart';
import 'package:spacetime_portfolio/space/scroll/loading_cover_arrival.dart';
import 'package:spacetime_portfolio/space/scroll/swing_in_arrival.dart';

import '../../matchers.dart';
import 'scripts.dart';

void main() {
  final landing = wideWindowScript().shotAt(0, spinDrift: 0);

  Camera cameraOf(Arrival arrival, {required double remaining}) =>
      arrival.shotAt(landing, remaining: remaining).camera;

  for (final arrival in <Arrival>[
    const SwingInArrival(),
    const DollyZoomArrival(),
    const DollyZoomArrival.reverse(),
  ]) {
    test('${arrival.runtimeType} starts away from the shot and ends on it', () {
      final start = cameraOf(arrival, remaining: 1);
      final end = cameraOf(arrival, remaining: 0);
      expect(
        start.position.distanceTo(landing.camera.position),
        greaterThan(1),
      );
      expect(end.position.distanceTo(landing.camera.position), nearlyEquals(0));
      expect(end.forward.distanceTo(landing.camera.forward), nearlyEquals(0));
      expect(end.focalLength, nearlyEquals(landing.camera.focalLength));
      expect(end.roll, nearlyEquals(landing.camera.roll));
    });
  }

  test('the swing-in keeps the camera at its distance from its target', () {
    expect(
      cameraOf(const SwingInArrival(), remaining: 0.6).fromTarget.distance,
      nearlyEquals(landing.camera.fromTarget.distance),
    );
  });

  for (final (name, dollyZoom, isStartFarther) in [
    ('dolly zoom', const DollyZoomArrival(), true),
    ('reverse dolly zoom', const DollyZoomArrival.reverse(), false),
  ]) {
    test('the $name keeps the target the same size on the screen', () {
      final start = cameraOf(dollyZoom, remaining: 1);
      expect(
        start.focalLength / start.fromTarget.distance,
        nearlyEquals(
          landing.camera.focalLength / landing.camera.fromTarget.distance,
        ),
      );
      expect(
        start.fromTarget.distance > landing.camera.fromTarget.distance,
        isStartFarther,
      );
    });
  }

  test('the loading cover starts whole and is gone at the end', () {
    const cover = LoadingCoverArrival();
    expect(cover.shotAt(landing, remaining: 1).loadingCoverOpacity, 1);
    expect(cover.shotAt(landing, remaining: 0).loadingCoverOpacity, 0);
    expect(
      cover.shotAt(landing, remaining: 1).camera.position.distanceTo(
        landing.camera.position,
      ),
      nearlyEquals(0),
    );
  });
}
