import 'dart:ui';

import '../../space/frame_snapshot.dart';
import '../pixel_art/art_pixel_grid.dart';

abstract interface class SceneRenderer {
  /// Draws [frame] into [parts], which are in art pixels.
  void paint(
    Canvas canvas,
    FrameSnapshot frame,
    ArtPixelGrid grid, {
    required List<Rect> parts,
  });
}
