import 'dart:ui';

/// The sky as `shaders/include/cached_sky.glsl` reads it: the faces of a cube
/// around the camera in two rows of three, with [cells] pixels across a face.
class SkyImage {
  const SkyImage(this.image, {required this.cells});

  final Image image;
  final int cells;

  void dispose() => image.dispose();
}
