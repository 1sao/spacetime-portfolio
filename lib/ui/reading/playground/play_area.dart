import 'dart:ui';

/// The space in which the logos fall. Positions are from its top left corner.
///
/// Its floor has a gap at each end. The logos fall out from behind an obstacle,
/// and then bounce off it.
class PlayArea {
  const PlayArea({
    required this.size,
    required this.floorGapWidth,
    required this.textLines,
    required this.obstacleParts,
    required this.dropPoint,
  });

  final Size size;
  final double floorGapWidth;
  final List<Rect> textLines;

  /// Convex polygons with at most 8 corners.
  final List<List<Offset>> obstacleParts;
  final Offset dropPoint;

  /// The same space in a unit of length that is [unit] times as long.
  PlayArea operator /(double unit) => PlayArea(
    size: size / unit,
    floorGapWidth: floorGapWidth / unit,
    textLines: [for (final line in textLines) line / unit],
    obstacleParts: [
      for (final part in obstacleParts)
        [for (final corner in part) corner / unit],
    ],
    dropPoint: dropPoint / unit,
  );
}

extension RectDivision on Rect {
  /// The same rectangle in a unit of length that is [unit] times as long.
  Rect operator /(double unit) => topLeft / unit & size / unit;
}
