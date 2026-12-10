import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/scroll/scroll_script.dart';

import '../station/stations.dart';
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

  test('the departure from the Landing is 0 at the Landing and 1 from the '
      'first section on', () {
    double fractionAt(int index) =>
        script.landingDepartureFractionAt(script.stations[index].scrollTime);
    expect(fractionAt(0), 0);
    expect(fractionAt(1), 1);
    expect(fractionAt(script.stations.length - 1), 1);
  });

  test('a script with only the Landing gives 0 as the departure', () {
    final landing = ScrollScript.showing(wideWindowStations().first);
    expect(landing.landingDepartureFractionAt(1), 0);
  });
}
