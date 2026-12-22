import 'dart:ui';

import 'package:vector_math/vector_math_64.dart' show Matrix4;

// TODO: Measure the frame time of a save layer for each layer, against one
//  save layer for the whole scene with an offGridShare of 0. Most of a
//  frame's cost is per layer, not per art pixel.

/// The screen's grid of art pixels.
///
/// A layer that snaps to the grid keeps its art pixels as it moves. It is
/// drawn with its anchor (a body's center, the hole, the sky's origin) in the
/// middle of an art pixel, and then moved to the anchor's exact place. The
/// stars always snap; the hole and the bodies snap while the Landing shows.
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

  /// The layer whose anchor is at [anchor]. [drawnAnchor] is where the anchor
  /// is in the frame that the layer is drawn from, if that is an earlier
  /// frame.
  LayerOnGrid snap(Offset anchor, {Offset? drawnAnchor}) {
    final snappedAnchor = _middleOfArtPixelAt(anchor);
    return LayerOnGrid._(
      this,
      drawnToSnapped: snappedAnchor - (drawnAnchor ?? anchor),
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
    this._grid, {
    required this.drawnToSnapped,
    required this.moveAfterDrawing,
  });

  final ArtPixelGrid _grid;

  /// The move, in logical pixels, from the anchor in the drawn frame to the
  /// middle of its art pixel.
  final Offset drawnToSnapped;

  /// The move, in logical pixels, that the layer makes after it is drawn.
  final Offset moveAfterDrawing;

  /// The same snap, moved so that the point at [drawn] in the drawn frame
  /// lands on [exact].
  LayerOnGrid followingPoint({required Offset drawn, required Offset exact}) =>
      LayerOnGrid._(
        _grid,
        drawnToSnapped: drawnToSnapped,
        moveAfterDrawing: exact - drawn - drawnToSnapped,
      );

  /// What the layer draws of [boxes] to show in [shownIn], once it moves.
  List<Rect> partsToDraw(List<Rect> boxes, {required List<Rect> shownIn}) {
    final wholeArtPixels = _grid._wholeArtPixelsIn(moveAfterDrawing);
    return [
      for (final part in shownIn.map((part) => part.shift(-wholeArtPixels)))
        for (final box in boxes)
          if (box.overlaps(part)) box.intersect(part),
    ];
  }

  /// Draws [partsToDraw] with [shader], grows them to the screen and moves
  /// them by the whole art pixels of [moveAfterDrawing], and by the rest as far
  /// as [ArtPixelGrid.offGridShare] goes.
  void draw(Canvas canvas, List<Rect> partsToDraw, FragmentShader shader) {
    if (partsToDraw.isEmpty) return;
    final onGridPart = _grid._wholeArtPixelsIn(moveAfterDrawing) / _grid.scale;
    final offGridPart = moveAfterDrawing - onGridPart;
    canvas.drawGrown(
      partsToDraw,
      shader,
      _grid,
      offset: onGridPart + offGridPart * _grid.offGridShare,
    );
  }
}

extension _GrownLayer on Canvas {
  /// Draws [parts] with [shader], with each art pixel as a square of [grid],
  /// and moves them by [offset].
  void drawGrown(
    List<Rect> parts,
    FragmentShader shader,
    ArtPixelGrid grid, {
    required Offset offset,
  }) {
    final ArtPixelGrid(:pixelRatio, :devicePixelsPerArtPixel) = grid;
    // Move by whole device pixels. Without this, the art pixels differ in
    // size.
    double toWholeDevicePixels(double value) =>
        (value * pixelRatio).round() / pixelRatio;
    final factor = devicePixelsPerArtPixel.toDouble();
    final bounds = parts.reduce((all, part) => all.expandToInclude(part));
    this
      ..saveLayer(
        bounds.topLeft / pixelRatio & bounds.size / pixelRatio,
        Paint()
          ..imageFilter = ImageFilter.matrix(
            (Matrix4.diagonal3Values(factor, factor, 1)..setTranslationRaw(
                  toWholeDevicePixels(offset.dx),
                  toWholeDevicePixels(offset.dy),
                  0,
                ))
                .storage,
            filterQuality: .none,
          ),
      )
      // One device pixel of the layer is one art pixel.
      ..scale(1 / pixelRatio)
      ..drawParts(parts, shader)
      ..restore();
  }

  void drawParts(Iterable<Rect> parts, FragmentShader shader) {
    // Draw without antialiasing, so that parts that share an edge leave no
    // seam.
    final paint = Paint()
      ..shader = shader
      ..isAntiAlias = false;
    for (final part in parts) {
      drawRect(part, paint);
    }
  }
}
