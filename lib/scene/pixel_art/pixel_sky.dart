import 'dart:async';
import 'dart:ui';

import 'nebula.dart';
import 'pixel_art.dart';
import 'ramps.dart';

/// The site's sky as a drawing: an image of its clouds.
class PixelSky {
  bool _isStarted = false;
  bool _isComputed = false;
  ({Image image, int cells})? _image;

  bool get isComputed => _isComputed;

  /// Computes the sky, which takes a few tenths of a second.
  void start() {
    if (_isStarted) return;
    _isStarted = true;
    unawaited(_compute());
  }

  /// The image of the clouds and its cells across a face. Null until it is
  /// drawn.
  ({Image image, int cells})? get nebula {
    start();
    return _image;
  }

  Future<void> _compute() async {
    final nebula = Nebula.compute();
    _isComputed = true;
    _image = await nebula.toImage(ramps: nebulaRamps, change: ArtGrading.undo);
  }

  void dispose() {
    _image?.image.dispose();
  }
}
