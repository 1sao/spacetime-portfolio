import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../render/sky/sky_cache.dart';
import 'nebula.dart';
import 'pixel_art.dart';
import 'ramps.dart';
import 'star_density.dart';
import 'star_nest.dart';

/// Whether the scene has the sky of [PixelArtEffect.stars].
final hasDrawnSkyProvider = Provider<bool>(
  (ref) => ref.watch(
    pixelArtProvider.select(
      (pixelArt) => pixelArt?.effects.contains(PixelArtEffect.stars) ?? false,
    ),
  ),
);

/// The site's sky as a drawing: an image of its clouds, and how many stars
/// each part of it has.
///
/// The result is the same on every visit and every screen, so a finished look
/// can load it as a file.
class PixelSky {
  PixelSky(this._cache);

  /// About one for each art pixel of a desktop screen.
  static const _nestCells = 576;

  final SkyCache _cache;
  bool _isStarted = false;
  Nebula? _nebula;
  ({Image image, int cells})? _image;
  (double brightness, PixelArtLook look)? _imageKey;
  (double brightness, PixelArtLook look)? _drawnKey;

  /// Whether the sky is computed, or an image of it is drawn. A frame drawn
  /// before it ends has no sky or an old one.
  bool get isBusy => _isStarted && (_image == null || _drawnKey != _imageKey);

  bool get isComputed => _nebula != null;

  /// The image of [StarDensity]. Null until it is computed.
  Image? starDensity;

  /// Computes the sky, which takes a few tenths of a second.
  void start() {
    if (_isStarted) return;
    _isStarted = true;
    unawaited(_compute());
  }

  /// The image of the clouds and its cells across a face. Null until it is
  /// computed. While the image of a new [brightness] or [look] is computed, it
  /// is the last one.
  ({Image image, int cells})? nebulaFor(double brightness, PixelArtLook look) {
    start();
    final nebula = _nebula;
    if (nebula == null) return null;
    final key = (brightness, look);
    if (key != _imageKey) {
      _imageKey = key;
      unawaited(_draw(nebula, key));
    }
    return _image;
  }

  Future<void> _compute() async {
    final nest = await StarNest.bake(_cache, _nestCells);
    final nebula = _nebula = Nebula.of(nest);
    starDensity = await StarDensity.imageOf(nebula.starLight);
  }

  Future<void> _draw(
    Nebula nebula,
    (double brightness, PixelArtLook look) key,
  ) async {
    final (brightness, look) = key;
    final image = await nebula.toImage(
      ramps: nebulaRampsAt(
        look.skyColorfulness,
        look.skyStyle,
        look.skyPalette,
      ),
      brightness: brightness,
      style: look.skyStyle,
      change: look.beforeGrading,
    );
    if (_imageKey != key) return image.image.dispose();
    _image?.image.dispose();
    _image = image;
    _drawnKey = key;
  }

  void dispose() {
    _image?.image.dispose();
    starDensity?.dispose();
  }
}
