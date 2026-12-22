import 'dart:ui';

import 'package:spacetime_portfolio/scene/pixel_art/art_pixel_grid.dart';
import 'package:spacetime_portfolio/scene/pixel_art/crossfade.dart';
import 'package:spacetime_portfolio/scene/pixel_art/pixel_art_table.dart';
import 'package:spacetime_portfolio/scene/pixel_art/ramp.dart';
import 'package:spacetime_portfolio/scene/pixel_art/sky/sky_look.dart';
import 'package:spacetime_portfolio/scene/pixel_art/sky/sky_textures.dart';
import 'package:spacetime_portfolio/scene/render/bodies/gas_textures.dart';
import 'package:spacetime_portfolio/scene/render/bodies/kepler_textures.dart';
import 'package:spacetime_portfolio/scene/render/hole/hole_textures.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_textures.dart';
import 'package:spacetime_portfolio/scene/render/shader/blank_image.dart';

SceneTextures blankSceneTextures({
  GasTextures? gas,
  HoleTextures? hole,
  Color skyColor = const Color(0xFF000000),
  PixelArtTables? art,
}) => SceneTextures(
  gas: gas ?? GasTextures.blank(),
  kepler: KeplerTextures.blank(),
  hole: hole ?? BlankHoleTextures(),
  // An empty sky, of tone 0 on the cold ramp, which has the sky's color for
  // every tone.
  sky: SkyTextures(
    const Color(0xFF000000).imageOf(width: 1, height: 1),
    seed: 0,
    cells: 1,
    ramps: skyColor.imageOf(width: skyToneCount, height: 2),
  ),
  art: art ?? PixelArtTables.blank(),
);

/// Art colors that keep each color as it is, up to the table's steps, so that
/// a test sees the scene's own colors.
Future<PixelArtTables> ownColorTables() async => PixelArtTables(
  await PixelArtTable.of((color) => color.toBytes()),
  const {},
  Crossfade.blank(),
);

/// The grid of a scene at full size, one art pixel for each logical pixel.
const fullSizeGrid = ArtPixelGrid(devicePixelsPerArtPixel: 1, pixelRatio: 1);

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
  /// An image of [width] by [height] pixels of this color.
  Image imageOf({required int width, required int height}) {
    final recorder = PictureRecorder();
    Canvas(recorder).drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..color = this,
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();
    return image;
  }
}
