import 'dart:ui';

import 'package:spacetime_portfolio/scene/pixel_art/crossfade.dart';
import 'package:spacetime_portfolio/scene/pixel_art/held_body_views.dart';
import 'package:spacetime_portfolio/scene/pixel_art/pixel_art_table.dart';
import 'package:spacetime_portfolio/scene/pixel_art/tone.dart';
import 'package:spacetime_portfolio/scene/render/bodies/gas_textures.dart';
import 'package:spacetime_portfolio/scene/render/bodies/kepler_textures.dart';
import 'package:spacetime_portfolio/scene/render/hole/hole_textures.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_textures.dart';
import 'package:spacetime_portfolio/scene/render/scene_resolution.dart';
import 'package:spacetime_portfolio/scene/render/shader/blank_image.dart';
import 'package:spacetime_portfolio/scene/render/sky/sky_image.dart';

SceneTextures blankSceneTextures({
  GasTextures? gas,
  HoleTextures? hole,
  Color skyColor = const Color(0xFF000000),
  PixelArtTables? art,
}) => SceneTextures(
  gas: gas ?? GasTextures.blank(),
  kepler: KeplerTextures.blank(),
  hole: hole ?? BlankHoleTextures(),
  sky: SkyImage(skyColor.onePixelImage, cells: 1),
  art: art ?? PixelArtTables.blank(),
);

extension SceneTexturesDisposal on SceneTextures {
  /// Disposes [sky] and [art] too, which [SceneTextures.dispose] leaves to
  /// the provider that made them.
  void disposeAll() {
    dispose();
    sky.dispose();
    art.dispose();
  }
}

/// Art colors that keep each color as it is, up to the table's steps, so that
/// a test sees the scene's own colors.
Future<PixelArtTables> ownColorTables() async => PixelArtTables(
  await PixelArtTable.of((color) => color.toBytes()),
  const {},
  Crossfade.blank(),
);

/// The scene at full size, one pixel for each logical pixel.
SceneResolution fullSizeResolution({required double skyFocalLength}) =>
    SceneResolution(
      pixelRatio: 1,
      skyFocalLength: skyFocalLength,
      scale: 1,
      heldBodyViews: HeldBodyViews(),
      twinklesPerSecond: 0,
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
