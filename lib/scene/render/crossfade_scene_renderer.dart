import 'dart:ui';

import '../../space/frame_snapshot.dart';
import '../pixel_art/crossfade.dart';
import 'scene_renderer.dart';
import 'scene_resolution.dart';

/// Draws a frame with [current]. During a crossfade, it then draws the frame
/// that fades out ([FrameSnapshot.outgoingFrame]) over it with [outgoing].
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
    SceneResolution resolution, {
    required List<Rect> parts,
  }) {
    final outgoingFrame = frame.outgoingFrame;
    if (outgoingFrame == null) {
      current.paint(canvas, frame, resolution, parts: parts);
      return;
    }
    final (frame: fadingFrame, :opacity) = outgoingFrame;
    current.paint(
      canvas,
      frame,
      resolution.inCrossfade(1 - opacity),
      parts: parts,
    );
    // Draw the outgoing frame in a layer, so that the crossfade removes the
    // same pixels from all its layers.
    canvas.saveLayer(null, Paint());
    outgoing.paint(
      canvas,
      fadingFrame,
      resolution.inCrossfade(opacity),
      parts: parts,
    );
    crossfade.apply(
      canvas,
      opacity,
      artPixel: resolution.enlargement == null ? 1 : 1 / resolution.scale,
    );
    canvas.restore();
  }
}
