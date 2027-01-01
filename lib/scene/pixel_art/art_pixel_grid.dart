import 'dart:ui';

/// The screen's grid of art pixels.
///
/// A layer that snaps to the grid keeps its art pixels as it moves. It is
/// drawn with its anchor (a body's center, the hole, the sky's origin) in the
/// middle of an art pixel, and then moved to the anchor's exact place.
///
/// Offsets are in logical pixels, and a layer's rectangles are in art pixels.
class ArtPixelGrid {
  const ArtPixelGrid({
    required this.devicePixelsPerArtPixel,
    required this.pixelRatio,
    this.offGridShare = 1,
  });

  final int devicePixelsPerArtPixel;

  /// The screen's device pixels for each logical pixel.
  final double pixelRatio;

  /// How much of the move that is left after whole art pixels the layer
  /// makes: 0 keeps it on the grid, 1 takes it to its exact place.
  final double offGridShare;

  /// The art pixels for each logical pixel, on each axis.
  double get scale => pixelRatio / devicePixelsPerArtPixel;

  /// A layer that is drawn where its frame has it.
  LayerOnGrid get unsnapped =>
      LayerOnGrid._(this, drawnToSnapped: .zero, moveAfterDrawing: .zero);

  /// The layer whose anchor is at [anchor].
  LayerOnGrid snap(Offset anchor) {
    final snappedAnchor = _middleOfArtPixelAt(anchor);
    return LayerOnGrid._(
      this,
      drawnToSnapped: snappedAnchor - anchor,
      moveAfterDrawing: anchor - snappedAnchor,
    );
  }

  /// Maps [rect] from logical pixels to art pixels.
  Rect toArtPixels(Rect rect) => rect.topLeft * scale & rect.size * scale;

  ArtPixelGrid withOffGridShare(double offGridShare) => ArtPixelGrid(
    devicePixelsPerArtPixel: devicePixelsPerArtPixel,
    pixelRatio: pixelRatio,
    offGridShare: offGridShare,
  );

  Offset _middleOfArtPixelAt(Offset point) =>
      Offset(
        (point.dx * scale).floor() + 0.5,
        (point.dy * scale).floor() + 0.5,
      ) /
      scale;

  /// [offset] in whole art pixels.
  Offset _wholeArtPixelsIn(Offset offset) {
    // Add a little, because rounding error can put a move of exactly half an
    // art pixel just under the half, and then it rounds down.
    double round(double value) => (value * scale + 0.5 + 1e-6).floorToDouble();
    return Offset(round(offset.dx), round(offset.dy));
  }
}

/// A layer of the scene, snapped to an [ArtPixelGrid].
class LayerOnGrid {
  const LayerOnGrid._(
    this.grid, {
    required this.drawnToSnapped,
    required this.moveAfterDrawing,
  });

  final ArtPixelGrid grid;

  /// The move, in logical pixels, from the anchor to the middle of its art
  /// pixel.
  final Offset drawnToSnapped;

  /// The move, in logical pixels, that the layer makes after it is drawn.
  final Offset moveAfterDrawing;

  /// What the layer draws of [boxes] to show in [shownIn], once it moves.
  List<Rect> partsToDraw(List<Rect> boxes, {required List<Rect> shownIn}) {
    final wholeArtPixels = grid._wholeArtPixelsIn(moveAfterDrawing);
    return [
      for (final part in shownIn.map((part) => part.shift(-wholeArtPixels)))
        for (final box in boxes)
          if (box.overlaps(part)) box.intersect(part),
    ];
  }

  /// The part of [moveAfterDrawing] that the layer makes on the screen, in
  /// logical pixels: all its whole art pixels, and [ArtPixelGrid.offGridShare]
  /// of the rest.
  Offset get offsetOnScreen {
    final onGridPart = grid._wholeArtPixelsIn(moveAfterDrawing) / grid.scale;
    final offGridPart = moveAfterDrawing - onGridPart;
    return onGridPart + offGridPart * grid.offGridShare;
  }
}
