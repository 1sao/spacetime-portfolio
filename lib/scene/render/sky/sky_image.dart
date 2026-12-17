import 'dart:ui';

/// The sky's light, baked once at load. [cells] is the number of pixels across
/// one face of the cube around the camera.
class SkyImage {
  const SkyImage(this.image, {required this.cells});

  final Image image;
  final int cells;

  void dispose() => image.dispose();
}
