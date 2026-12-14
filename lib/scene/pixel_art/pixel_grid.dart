import 'dart:ui';

import 'package:vector_math/vector_math_64.dart';

import '../../space/frame_snapshot.dart';
import '../render/scene_renderer.dart';
import '../render/scene_resolution.dart';
import 'pixel_art.dart';

/// Where a point of the scene lies on the grid of art pixels.
class GridPlace {
  const GridPlace._(this.shift, this.column, this.row);

  /// What moves the point to the middle of its art pixel, in logical pixels.
  final Offset shift;

  /// The point's art pixel.
  final int column;
  final int row;
}

/// Grows one layer of the scene, so that each can move on its own.
class LayerEnlargement {
  const LayerEnlargement({
    required this.pixelRatio,
    required this.factor,
    required this.filterQuality,
  });

  /// The screen's device pixels for each logical pixel.
  final double pixelRatio;

  /// The device pixels across one art pixel.
  final double factor;

  final FilterQuality filterQuality;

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
  /// Null if the layers do not snap, or [point] is behind the camera.
  ///
  /// A layer that is drawn around [point], moved by the shift, has the same
  /// pixels wherever it is on the screen. Without this, its pixels change with
  /// each small move of the camera.
  GridPlace? placeOnGrid(FrameSnapshot frame, Vector3 point) {
    if (!hasEffect(PixelArtEffect.snapping)) return null;
    final pixel = frame.camera.project(point, frame.screen);
    if (pixel == null) return null;
    final drawn = pixel * scale;
    final (column, row) = (drawn.x.floor(), drawn.y.floor());
    return GridPlace._(
      Offset(column + 0.5 - drawn.x, row + 0.5 - drawn.y) / scale,
      column,
      row,
    );
  }

  /// Draws the [parts] of a layer that is drawn around [center].
  void drawLayer(
    Canvas canvas,
    FrameSnapshot frame,
    Vector3 center,
    List<Rect> parts,
    FragmentShader shader,
  ) {
    final enlargement = this.enlargement;
    if (enlargement == null) {
      canvas.drawParts(parts, shader);
      return;
    }
    // Moves the layer back to where it is between two art pixels.
    final shift = placeOnGrid(frame, center)?.shift ?? Offset.zero;
    enlargement.draw(canvas, parts, shader, offset: -shift);
  }
}
