import 'dart:ui';

import 'package:spacetime_portfolio/scene/pixel_art/pixel_sky.dart';
import 'package:spacetime_portfolio/scene/render/bodies/gas_textures.dart';
import 'package:spacetime_portfolio/scene/render/bodies/kepler_textures.dart';
import 'package:spacetime_portfolio/scene/render/hole/hole_textures.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_textures.dart';
import 'package:spacetime_portfolio/scene/render/shader/blank_image.dart';
import 'package:spacetime_portfolio/scene/render/sky/sky_cache.dart';

SceneTextures blankSceneTextures({
  GasTextures? gas,
  HoleTextures? hole,
  Color skyColor = const Color(0xFF000000),
}) => SceneTextures(
  bakeLargeGas: () => gas ?? GasTextures.blank(),
  gas: GasTextures.blank(),
  kepler: KeplerTextures.blank(),
  hole: hole ?? BlankHoleTextures(),
  sky: OneColorSky(skyColor),
);

class BlankHoleTextures implements HoleTextures {
  @override
  final diskPattern = blankImage();

  @override
  final path = blankImage();

  @override
  List<Image> get images => [diskPattern, path];

  @override
  void dispose() {
    diskPattern.dispose();
    path.dispose();
  }
}

class OneColorSky implements SkyCache {
  OneColorSky(Color color) : _image = color.onePixelImage;

  final Image _image;

  @override
  Image imageFor(double cells) => _image;

  @override
  final PixelSky pixelSky = _NoPixelSky();

  @override
  void dispose() => _image.dispose();
}

/// A sky whose clouds and stars are never ready, so the scene draws
/// [OneColorSky] alone.
class _NoPixelSky implements PixelSky {
  @override
  bool get isComputed => false;

  @override
  ({Image image, int cells})? get nebula => null;

  @override
  void start() {}

  @override
  void dispose() {}
}

extension on Color {
  Image get onePixelImage {
    final recorder = PictureRecorder();
    Canvas(recorder)
        .drawRect(const Rect.fromLTWH(0, 0, 1, 1), Paint()..color = this);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(1, 1);
    picture.dispose();
    return image;
  }
}
