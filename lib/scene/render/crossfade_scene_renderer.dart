import 'dart:ui';

import '../../space/frame_snapshot.dart';
import '../pixel_art/art_pixel_grid.dart';
import '../pixel_art/crossfade.dart';
import 'loading/loading_cover_color.dart';
import 'scene_renderer.dart';

/// Draws a frame with [current]. During a crossfade, it then draws the frame
/// that fades out ([FrameSnapshot.outgoingFrame]) over it with [outgoing].
/// Last, it draws what is left of the loading cover.
class CrossfadeSceneRenderer implements SceneRenderer {
  const CrossfadeSceneRenderer({
    required this.current,
    required this.outgoing,
    required this.crossfade,
  });

  final SceneRenderer current;
  final SceneRenderer outgoing;
  final Crossfade crossfade;

  @override
  void paint(
    Canvas canvas,
    FrameSnapshot frame,
    ArtPixelGrid grid, {
    required List<Rect> parts,
  }) {
    _paintFrames(canvas, frame, grid, parts: parts);
    final coverOpacity = frame.loadingCoverOpacity;
    if (coverOpacity > 0) {
      canvas
        ..saveLayer(null, Paint())
        ..drawColor(loadingCoverColor, .src);
      crossfade.apply(canvas, coverOpacity, artPixel: 1 / grid.scale);
      canvas.restore();
    }
  }

  void _paintFrames(
    Canvas canvas,
    FrameSnapshot frame,
    ArtPixelGrid grid, {
    required List<Rect> parts,
  }) {
    final outgoingFrame = frame.outgoingFrame;
    if (outgoingFrame == null) {
      current.paint(canvas, frame, grid, parts: parts);
      return;
    }
    final (frame: fadingFrame, :opacity) = outgoingFrame;
    current.paint(canvas, frame, grid.inCrossfade(1 - opacity), parts: parts);
    // Draw the outgoing frame in a layer, so that the crossfade removes the
    // same pixels from all its layers.
    canvas.saveLayer(null, Paint());
    outgoing.paint(
      canvas,
      fadingFrame,
      grid.inCrossfade(opacity),
      parts: parts,
    );
    crossfade.apply(canvas, opacity, artPixel: 1 / grid.scale);
    canvas.restore();
  }
}

extension on ArtPixelGrid {
  /// For a frame that a crossfade shows at [opacity]. Keeps the frame's layers
  /// on the grid until most of the frame shows. Without this, the crossfade
  /// would cut their art pixels.
  ArtPixelGrid inCrossfade(double opacity) => withOffGridShare(
    ((opacity - _maxOpacityOnGrid) / (1 - _maxOpacityOnGrid)).clamp(0.0, 1.0),
  );
}

const _maxOpacityOnGrid = 0.75;
