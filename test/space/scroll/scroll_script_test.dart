import 'package:flutter_test/flutter_test.dart';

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
}
