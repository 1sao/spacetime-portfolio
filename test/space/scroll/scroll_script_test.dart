import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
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
      final station = script.shotAt(offset, spinDrift: 0).station;
      expect(script.isLandingAt(offset), station.isLanding, reason: '$offset');
    }
  });

  test("while the page shows the hole's station, no body is in front of the "
      'hole', () {
    final station = script.stations.last;
    final camera = station.cameraAt(station.middleOffset, station.scrollTime);
    final toHole = -camera.position;
    for (final MapEntry(key: section, value: body) in bodies.entries) {
      final toBody = body.positionAt(station.scrollTime) - camera.position;
      if (toBody.length > toHole.length) continue;
      expect(
        toBody.angleTo(toHole),
        greaterThan(
          math.asin(body.reach / toBody.length) +
              math.asin(holeShadowRadius / toHole.length),
        ),
        reason: section.name,
      );
    }
  });
}
