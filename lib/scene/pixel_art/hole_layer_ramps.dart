import 'dart:ui';

import 'ramp.dart';
import 'sky/sky_look.dart';

/// The ramps of the hole's layer: the disk's.
const List<Ramp> holeLayerRamps = [_diskRamp];

// Start the disk at the empty sky, so that the hole's shadow has the empty
// sky's color.
const _diskRamp = Ramp([
  emptySkyColor,
  Color(0xFF1A0A10),
  Color(0xFF3A1218),
  Color(0xFF74211F),
  Color(0xFFC4472B),
  Color(0xFFF2913D),
  Color(0xFFFFD27A),
  Color(0xFFFFF6DC),
]);
