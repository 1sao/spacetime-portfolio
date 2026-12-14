import 'dart:ui';

import 'package:flutter/foundation.dart';

/// The images that a shader reads.
class Samplers {
  Samplers(this._shader);

  final FragmentShader _shader;
  List<Image> _images = const [];

  /// [images] are in the order in which the shader's files declare their
  /// samplers.
  void set(List<Image> images, {Image? unfiltered}) {
    // On the web, the engine can free a sampler's image between frames, and
    // then the textures read as black. Each frame sets them again.
    if (!kIsWeb && listEquals(images, _images)) return;
    _images = images;
    for (final (index, image) in images.indexed) {
      // Low filter quality because the planets and the hole read between
      // texels.
      _shader.setImageSampler(
        index,
        image,
        filterQuality: image == unfiltered ? .none : .low,
      );
    }
  }
}
