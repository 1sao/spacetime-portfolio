import 'package:spacetime_portfolio/content/content.dart';
import 'package:spacetime_portfolio/space/scroll/scroll_script.dart';
import 'package:spacetime_portfolio/space/scroll/section_span.dart';
import 'package:spacetime_portfolio/space/scroll/station_placement.dart';
import 'package:spacetime_portfolio/space/system/system.dart';

import '../station/stations.dart';

/// The site's script on a wide window 800 px high, with five sections that
/// are taller than the window.
ScrollScript wideWindowScript() => ScrollScript(
  stations: wideWindowStations(),
  stationOffsets: StationPlacement.besidePanel.scrollOffsetsOf(
    sectionsBetween([700, 2600, 3800, 6000, 7400, 9400]),
    viewHeight: wideWindowViewHeight,
    maxScroll: 8600,
  ),
  scrollTimes: [
    0,
    for (final section in SectionId.values) orbitTimeOf(section),
  ],
);

/// Sections with no space between them.
List<SectionSpan> sectionsBetween(List<double> boundaries) => [
  for (var section = 0; section + 1 < boundaries.length; section++)
    SectionSpan(top: boundaries[section], bottom: boundaries[section + 1]),
];

const wideWindowViewHeight = 800.0;

extension StationMiddle on PositionedStation {
  /// A page offset well inside the station's scroll offsets.
  double get middleOffset => scrollOffsets.at(0.5);
}
