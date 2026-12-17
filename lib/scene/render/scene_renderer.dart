import 'dart:ui';

import '../../space/frame_snapshot.dart';
import 'scene_resolution.dart';

abstract interface class SceneRenderer {
  /// Draws [frame] into [parts], which are in art pixels.
  void paint(
    Canvas canvas,
    FrameSnapshot frame,
    SceneResolution resolution, {
    required List<Rect> parts,
  });
}
