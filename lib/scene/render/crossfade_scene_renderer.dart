import 'dart:ui';

import '../../space/frame_snapshot.dart';
import '../pixel_art/dissolve.dart';
import 'scene_renderer.dart';
import 'scene_resolution.dart';

/// Draws a frame with [current]. During a crossfade, it then draws the frame
/// that fades out ([FrameSnapshot.outgoingFrame]) over it with [outgoing].
class CrossfadeSceneRenderer implements SceneRenderer {
  const CrossfadeSceneRenderer({
    required this.current,
    required this.outgoing,
    required this.dissolve,
  });

  final SceneRenderer current;
  final SceneRenderer outgoing;

  /// Shows the outgoing frame in art pixels, in place of a fade.
  final Dissolve dissolve;

  @override
  void paint(
    Canvas canvas,
    FrameSnapshot frame,
    SceneResolution resolution, {
    required List<Rect> parts,
  }) {
    final outgoingFrame = frame.outgoingFrame;
    if (outgoingFrame == null) {
      current.paint(canvas, frame, resolution, parts: parts);
      return;
    }
    final (frame: fadingFrame, :opacity) = outgoingFrame;
    final dissolve = resolution.pixelArt == null ? null : this.dissolve;
    SceneResolution resolutionAt(double opacity) =>
        dissolve == null ? resolution : resolution.inDissolve(opacity);
    current.paint(canvas, frame, resolutionAt(1 - opacity), parts: parts);
    // In a layer, so that the frame fades as one image, not layer by layer.
    canvas.saveLayer(
      null,
      Paint()..color = Color.fromRGBO(0, 0, 0, dissolve == null ? opacity : 1),
    );
    outgoing.paint(canvas, fadingFrame, resolutionAt(opacity), parts: parts);
    dissolve?.apply(
      canvas,
      opacity,
      artPixel: resolution.enlargement == null ? 1 : 1 / resolution.scale,
    );
    canvas.restore();
  }
}
