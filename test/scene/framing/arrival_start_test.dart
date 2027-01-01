import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/content/site_content.dart';
import 'package:spacetime_portfolio/scene/framing/distance_off_screen.dart';
import 'package:spacetime_portfolio/scene/framing/focal_lengths.dart';
import 'package:spacetime_portfolio/scene/framing/landing_station.dart';
import 'package:spacetime_portfolio/space/camera/camera.dart';
import 'package:spacetime_portfolio/space/camera/screen_extent.dart';
import 'package:spacetime_portfolio/space/scroll/line_up_arrival.dart';
import 'package:spacetime_portfolio/space/scroll/scroll_script.dart';
import 'package:spacetime_portfolio/space/scroll/tilt_down_arrival.dart';
import 'package:spacetime_portfolio/space/station/station.dart';
import 'package:spacetime_portfolio/space/system/system.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import 'screens.dart';

void main() {
  final pageOrder = [for (final section in sections) ?bodies[section.id]];

  Shot landingShot(Screen screen) => ScrollScript.showing(
    Station.landing(
      landingFraming(
        screen,
        focalLength: FocalLengths.of(screen).stations,
        bodies: pageOrder,
        // Lifts the hole and the bodies as high as a floor can.
        floor: 0,
      ),
    ),
  ).shotAt(0);

  Shot tiltStart(Shot shot, Screen screen) =>
      TiltDownArrival(move: ValueNotifier(screen.landingDistanceOffScreen))
          .shotAt(shot, remaining: 1);

  void expectSystemBelow(Screen screen, Shot shot) => expect(
    shot.camera.topOf([
      (center: Vector3.zero(), radius: holeShadowRadius),
      for (final body in pageOrder)
        (center: body.positionAt(shot.clocks.orbitTime), radius: body.reach),
    ], screen),
    greaterThan(screen.height),
    reason: screen.name,
  );

  test('the tilt starts with the hole and the bodies below the screen', () {
    for (final screen in screens) {
      expectSystemBelow(screen, tiltStart(landingShot(screen), screen));
    }
  });

  test('the tilt and the line-up together start with the hole and the bodies '
      'below the screen', () {
    for (final screen in screens) {
      final lineUpStart = const LineUpArrival().shotAt(
        landingShot(screen),
        remaining: 1,
      );
      expectSystemBelow(screen, tiltStart(lineUpStart, screen));
    }
  });
}

extension on Camera {
  /// The highest pixel row that [spheres] reach. Leaves out those behind the
  /// camera.
  double topOf(List<Sphere> spheres, Screen screen) => verticalExtentOf(
    spheres.where((sphere) => project(sphere.center, screen) != null),
    screen,
  ).top;
}
