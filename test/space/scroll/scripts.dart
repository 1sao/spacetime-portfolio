import 'package:spacetime_portfolio/space/scroll/camera_route.dart';
import 'package:spacetime_portfolio/space/scroll/hold_lines.dart';
import 'package:spacetime_portfolio/space/scroll/hold_offsets.dart';
import 'package:spacetime_portfolio/space/scroll/scroll_script.dart';

import '../station/stations.dart';

/// The site's script on a wide window 800 px high, with five sections that
/// are taller than the window.
ScrollScript wideWindowScript() => ScrollScript(
  stations: wideWindowStations(),
  holdOffsets: holdOffsetsFor(
    sectionTops: [700, 2600, 3800, 6000, 7400],
    viewHeight: wideWindowViewHeight,
    maxScroll: 8600,
    lines: HoldLines.besidePanel,
  ),
  route: const CameraRoute.aroundTheHole(),
  viewHeight: wideWindowViewHeight,
);

const wideWindowViewHeight = 800.0;
