import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/content/site_content.dart';
import 'package:spacetime_portfolio/scene/framing/focal_lengths.dart';
import 'package:spacetime_portfolio/scene/framing/landing_station.dart';
import 'package:spacetime_portfolio/scene/framing/reading_screen_geometry.dart';
import 'package:spacetime_portfolio/scene/framing/section_framing.dart';
import 'package:spacetime_portfolio/scene/framing/section_stations.dart';
import 'package:spacetime_portfolio/space/camera/camera.dart';
import 'package:spacetime_portfolio/space/scroll/section_span.dart';
import 'package:spacetime_portfolio/space/station/station.dart';
import 'package:spacetime_portfolio/space/system/system.dart';
import 'package:vector_math/vector_math_64.dart';

import '../../matchers.dart';
import 'screens.dart';

void main() {
  final sectionBodies = [for (final section in sections) bodies[section.id]];

  /// Sections a screen tall, with the site's space between cards.
  ReadingScreenGeometry pageOn(Screen screen) {
    final height = screen.height;
    return ReadingScreenGeometry(
      sections: [
        for (var section = 0; section < sections.length; section++)
          SectionSpan(
            top: height * (1 + 1.3 * section),
            bottom: height * (2 + 1.3 * section),
          ),
      ],
      maxScroll: height * (1 + 1.3 * sections.length),
    );
  }

  List<Station> stationsOn(Screen screen, ReadingScreenGeometry page) {
    final focalLengths = FocalLengths.of(screen);
    return sectionStationsFor(
      sectionBodies,
      page,
      framing: SectionFraming.of(screen, focalLength: focalLengths.stations),
      landing: Station.landing(
        landingFraming(
          screen,
          focalLength: focalLengths.stations,
          bodies: const [],
          floor: double.infinity,
        ),
      ),
    );
  }

  test("at every window size, no section's station reaches the elevation "
      'clamp, at any orbit time', () {
    for (final screen in [...screens, const Screen(width: 390, height: 932)]) {
      final stations = stationsOn(screen, pageOn(screen));
      for (var orbitTime = 0.0; orbitTime < 30; orbitTime += 0.25) {
        for (final station in stations) {
          expect(
            station.cameraAt(orbitTime).fromTarget.elevation.abs(),
            lessThan(maxElevation),
            reason: '${screen.name} at $orbitTime',
          );
        }
      }
    }
  });

  test("between the cards, a body's station shows its body and the hole in "
      'the gap above its card, as the page scrolls', () {
    const screen = Screen(width: 390, height: 844);
    final page = pageOn(screen);
    final stations = stationsOn(screen, page);
    for (final (section, body) in sectionBodies.indexed) {
      if (body == null) continue;
      final gapMiddle = page.gapMiddleAbove(section);
      final gapBottom = page.sections[section].top;
      final gapTop = 2 * gapMiddle - gapBottom;
      for (final below in [0.1, 0.5, 0.8]) {
        final scrollOffset = gapMiddle - below * screen.height;
        final camera = stations[section].cameraAt(
          2,
          scrollOffset: scrollOffset,
        );
        double pageOffsetOf(Vector3 point) =>
            camera.project(point, screen)!.y + scrollOffset;
        double radiusOnScreen(Vector3 center, double radius) =>
            camera.focalLength * radius / center.distanceTo(camera.position);
        final position = body.positionAt(2);
        final reason = 'section $section, $below down the screen';
        expect(
          pageOffsetOf(position) + radiusOnScreen(position, body.radius),
          lessThan(gapBottom),
          reason: reason,
        );
        final hole = Vector3.zero();
        expect(
          pageOffsetOf(hole) - radiusOnScreen(hole, holeShadowRadius),
          greaterThan(gapTop),
          reason: reason,
        );
      }
    }
  });

  test("between the cards, a body's station keeps its body on the screen", () {
    const screen = Screen(width: 390, height: 844);
    final page = pageOn(screen);
    final stations = stationsOn(screen, page);
    for (final (section, body) in sectionBodies.indexed) {
      if (body == null) continue;
      for (final below in [-0.5, 1.5]) {
        final camera = stations[section].cameraAt(
          2,
          scrollOffset: page.gapMiddleAbove(section) - below * screen.height,
        );
        expect(
          camera.project(body.positionAt(2), screen)!.y,
          nearlyEquals(below.clamp(0.0, 1.0) * screen.height),
          reason: 'section $section, $below down the screen',
        );
      }
    }
  });
}
