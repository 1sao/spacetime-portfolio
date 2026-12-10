import 'dart:ui';

import '../../space/frame_snapshot.dart';
import 'scene_resolution.dart';

abstract interface class SceneRenderer {
  /// Draws [frame] into [parts], which are in the drawn scene's logical pixels.
  void paint(
    Canvas canvas,
    FrameSnapshot frame,
    SceneResolution resolution, {
    required List<Rect> parts,
  });
}

extension ShaderParts on Canvas {
  void drawParts(Iterable<Rect> parts, FragmentShader shader) {
    // Without antialiasing, parts that share an edge leave no seam.
    final paint = Paint()
      ..shader = shader
      ..isAntiAlias = false;
    for (final part in parts) {
      drawRect(part, paint);
    }
  }
}
