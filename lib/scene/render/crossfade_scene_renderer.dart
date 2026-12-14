import 'dart:ui';

import '../../space/frame_snapshot.dart';
import '../pixel_art/pixel_art.dart';
import 'scene_renderer.dart';
import 'scene_resolution.dart';

/// Draws a frame with [current]. During a crossfade, it then draws the frame
/// that fades out ([FrameSnapshot.outgoingFrame]) over it with [outgoing].
class CrossfadeSceneRenderer implements SceneRenderer {
  const CrossfadeSceneRenderer({required this.current, required this.outgoing});

  final SceneRenderer current;
  final SceneRenderer outgoing;

  @override
  void paint(
    Canvas canvas,
    FrameSnapshot frame,
    SceneResolution resolution, {
    required List<Rect> parts,
  }) {
    current.paint(canvas, frame, resolution, parts: parts);
    if (frame.outgoingFrame case (:final frame, :final opacity)) {
      final dissolve = resolution.hasEffect(PixelArtEffect.dissolve)
          ? resolution.pixelArt?.tables.dissolve
          : null;
      // In a layer, so that the frame fades as one image, not layer by layer.
      canvas.saveLayer(
        null,
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, dissolve == null ? opacity : 1),
      );
      outgoing.paint(canvas, frame, resolution, parts: parts);
      dissolve?.apply(
        canvas,
        opacity,
        artPixel: resolution.enlargement == null ? 1 : 1 / resolution.scale,
      );
      canvas.restore();
    }
  }
}
