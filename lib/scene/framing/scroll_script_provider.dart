import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/scroll/scroll_script.dart';
import '../../viewport/window_size.dart';
import 'landing_station.dart';
import 'reading_screen_geometry.dart';
import 'section_framing.dart';
import 'section_stations.dart';

/// Shows the Landing until the reading screen measures its sections.
final scrollScriptProvider = Provider<ScrollScript>((ref) {
  final landing = ref.watch(landingStationProvider);
  final page = ref.watch(measuredReadingScreenGeometryProvider);
  if (page == null) return ScrollScript.showing(landing);
  final viewHeight = ref.watch(
    windowSizeProvider.select((window) => window.smallHeight),
  );
  final placement = ref.watch(sectionFramingProvider).stationPlacement;
  return ScrollScript(
    stations: [landing, ...ref.watch(sectionStationsProvider)!],
    stationOffsets: placement.scrollOffsetsOf(
      page.sections,
      viewHeight: viewHeight,
      maxScroll: page.maxScroll,
    ),
  );
});
