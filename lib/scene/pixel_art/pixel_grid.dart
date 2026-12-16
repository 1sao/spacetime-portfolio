import 'dart:ui';

import 'package:vector_math/vector_math_64.dart';

import '../../space/frame_snapshot.dart';
import '../../space/system/turbulence.dart';
import '../render/scene_renderer.dart';
import '../render/scene_resolution.dart';
import 'held_body_views.dart';
import 'pixel_art.dart';

/// Where a layer of the scene lies on the grid of art pixels.
class GridPlace {
  const GridPlace._({
    required this.shift,
    required this.move,
    required this.holeMove,
    required this.column,
    required this.row,
  });

  /// What moves the layer's center to the middle of an art pixel, in logical
  /// pixels.
  final Offset shift;

  /// What moves the layer's center from the middle of its art pixel to its
  /// exact place on the screen, in logical pixels.
  final Offset move;

  /// What moves the images in the bent rays, so that they stay on the hole, in
  /// logical pixels. It differs from [move] if the layer is drawn from an
  /// earlier frame, where the hole was at another distance from the body.
  final Offset holeMove;

  /// The art pixel of the center.
  final int column;
  final int row;
}

// TODO: Measure the frame time of a save layer for each object, against one
//  for the whole scene without gliding. Most of a frame's cost is per layer,
//  not per art pixel.

/// Grows one layer of the scene, so that each can move on its own.
class LayerEnlargement {
  const LayerEnlargement({
    required this.pixelRatio,
    required this.factor,
    required this.filterQuality,
    this.glide = 1,
  });

  /// The screen's device pixels for each logical pixel.
  final double pixelRatio;

  /// The device pixels across one art pixel.
  final double factor;

  final FilterQuality filterQuality;

  /// How far a layer moves from the screen's grid of art pixels to its own
  /// place: 0 is not at all, 1 is all the way.
  final double glide;

  LayerEnlargement withGlide(double glide) => LayerEnlargement(
    pixelRatio: pixelRatio,
    factor: factor,
    filterQuality: filterQuality,
    glide: glide,
  );

  /// Draws [parts], in art pixels, and moves them by [offset], in logical
  /// pixels.
  void draw(
    Canvas canvas,
    List<Rect> parts,
    FragmentShader shader, {
    required Offset offset,
  }) {
    if (parts.isEmpty) return;
    // Whole device pixels, or the art pixels differ in size.
    double round(double value) => (value * pixelRatio).round() / pixelRatio;
    final bounds = parts.reduce((all, part) => all.expandToInclude(part));
    canvas
      ..saveLayer(
        bounds.topLeft / pixelRatio & bounds.size / pixelRatio,
        Paint()
          ..imageFilter = ImageFilter.matrix(
            (Matrix4.diagonal3Values(factor, factor, 1)
                  ..setTranslationRaw(round(offset.dx), round(offset.dy), 0))
                .storage,
            filterQuality: filterQuality,
          ),
      )
      // One device pixel of the layer is one art pixel.
      ..scale(1 / pixelRatio)
      ..drawParts(parts, shader)
      ..restore();
  }
}

extension PixelGrid on SceneResolution {
  /// The view to draw the body at [index] of [frame] from.
  BodyView viewOfBody(
    int index,
    FrameSnapshot frame, {
    required Turbulence gas,
  }) {
    final heldViews =
        hasEffect(PixelArtEffect.snapping) && hasEffect(PixelArtEffect.holding)
        ? pixelArt?.heldBodyViews
        : null;
    return heldViews?.viewOf(index, frame, scale: scale, gas: gas) ??
        (frame: frame, pose: frame.bodies[index]);
  }

  /// Where a layer around [center] lies on the grid. Null if the layers do not
  /// snap, or the center is behind the camera in one of the two frames.
  ///
  /// A layer that is drawn around its center, moved by the shift, has the same
  /// pixels wherever it is on the screen. Without this, its pixels change with
  /// each small move of the camera.
  ///
  /// The center is at [center] in [frame]. The layer is drawn from
  /// [drawnFrame], where it is at [drawnCenter].
  GridPlace? placeOnGrid(
    FrameSnapshot frame,
    Vector3 center, {
    required FrameSnapshot drawnFrame,
    required Vector3 drawnCenter,
  }) {
    if (!hasEffect(PixelArtEffect.snapping)) return null;
    final pixel = frame.pixelOf(center);
    final drawnPixel = drawnFrame.pixelOf(drawnCenter);
    if (pixel == null || drawnPixel == null) return null;
    final hole = frame.pixelOf(Vector3.zero());
    final drawnHole = drawnFrame.pixelOf(Vector3.zero());
    return _placePixel(
      pixel,
      drawnPixel: drawnPixel,
      holeMove: hole == null || drawnHole == null ? null : hole - drawnHole,
    );
  }

  /// Where a layer around [pixel] of the screen, in logical pixels, lies on the
  /// grid. Null if the layers do not snap.
  GridPlace? placePixelOnGrid(Offset pixel) =>
      hasEffect(PixelArtEffect.snapping)
      ? _placePixel(pixel, drawnPixel: pixel, holeMove: null)
      : null;

  /// [holeMove] is how far the hole moves from the drawn frame, or null if
  /// the layer moves as the hole does.
  GridPlace _placePixel(
    Offset pixel, {
    required Offset drawnPixel,
    required Offset? holeMove,
  }) {
    final (column, row) = (
      (pixel.dx * scale).floor(),
      (pixel.dy * scale).floor(),
    );
    final artPixelMiddle = Offset(column + 0.5, row + 0.5) / scale;
    final shift = artPixelMiddle - drawnPixel;
    final move = pixel - artPixelMiddle;
    return GridPlace._(
      shift: shift,
      move: move,
      holeMove: holeMove == null ? move : holeMove - shift,
      column: column,
      row: row,
    );
  }

  /// What a layer draws in [boxes], in art pixels, to show in [parts] of the
  /// screen once it is moved by [move], in logical pixels.
  List<Rect> layerParts(
    List<Rect> boxes, {
    required List<Rect> parts,
    required Offset move,
  }) {
    final wholeMove = _wholeMove(move);
    return [
      for (final part in parts.map((part) => part.shift(-wholeMove)))
        for (final box in boxes)
          if (box.overlaps(part)) box.intersect(part),
    ];
  }

  /// Draws [layerParts], moved by [move], in logical pixels. Without an
  /// [enlargement], the move is in whole art pixels.
  void drawLayer(
    Canvas canvas,
    List<Rect> layerParts,
    FragmentShader shader, {
    required Offset move,
  }) {
    if (layerParts.isEmpty) return;
    final wholeMove = _wholeMove(move);
    if (enlargement case final enlargement?) {
      final moveOnGrid = wholeMove / scale;
      enlargement.draw(
        canvas,
        layerParts,
        shader,
        offset: moveOnGrid + (move - moveOnGrid) * enlargement.glide,
      );
      return;
    }
    canvas
      ..save()
      ..translate(wholeMove.dx, wholeMove.dy)
      ..drawParts(layerParts, shader)
      ..restore();
  }

  /// [move] in whole art pixels.
  Offset _wholeMove(Offset move) {
    // A little more, or half an art pixel back can round to a whole one.
    double round(double value) => (value * scale + 0.5 + 1e-6).floorToDouble();
    return Offset(round(move.dx), round(move.dy));
  }
}

extension on FrameSnapshot {
  /// Null if [point] is behind the camera.
  Offset? pixelOf(Vector3 point) => switch (camera.project(point, screen)) {
    final pixel? => Offset(pixel.x, pixel.y),
    null => null,
  };
}
