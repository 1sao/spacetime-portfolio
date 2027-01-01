import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/camera/direction_and_distance.dart';
import 'package:spacetime_portfolio/space/system/system.dart';

import 'scripts.dart';

void main() {
  final script = wideWindowScript();

  test('a scroll past either end of the page shows the end stations, as a '
      'bounce does', () {
    final end = script.stations.last.scrollOffsets.end;
    expect(script.stationIndexAt(-200), 0);
    expect(script.stationIndexAt(end + 300), script.stations.length - 1);
  });

  test("where two stations' scroll offsets meet, the page shows the upper "
      'station', () {
    for (var index = 1; index < script.stations.length; index++) {
      final boundary = script.stations[index].scrollOffsets.start;
      expect(script.stationIndexAt(boundary), index - 1);
    }
  });

  test('the Landing shows wherever its station does', () {
    final end = script.stations.last.scrollOffsets.end;
    for (var offset = -100.0; offset <= end + 100; offset += 25) {
      final station = script.shotAt(offset).station;
      expect(script.isLandingAt(offset), station.isLanding, reason: '$offset');
    }
  });

  test("while the page shows a section's station, no other body is in front "
      'of the hole', () {
    for (final (index, station) in script.stations.indexed.skip(1)) {
      final camera = station.cameraAt(station.middleOffset, station.scrollTime);
      final toHole = -camera.position;
      for (final (bodyIndex, MapEntry(key: section, value: body))
          in bodies.entries.indexed) {
        if (bodyIndex == index - 1) continue;
        final toBody = body.positionAt(station.scrollTime) - camera.position;
        if (toBody.length > toHole.length) continue;
        expect(
          toBody.angleTo(toHole),
          greaterThan(
            math.asin(body.reach / toBody.length) +
                math.asin(holeShadowRadius / toHole.length),
          ),
          reason: '${section.name} at station $index',
        );
      }
    }
  });

  test(
    "every section's station sees the hole's disk from a little above it",
    () {
      for (final (index, station) in script.stations.indexed.skip(1)) {
        final camera = station.cameraAt(
          station.middleOffset,
          station.scrollTime,
        );
        expect(
          DirectionAndDistance.of(camera.position).elevation,
          inInclusiveRange(0.03, 0.1),
          reason: 'station $index',
        );
      }
    },
  );
}
