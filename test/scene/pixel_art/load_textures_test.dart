import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/pixel_art/body_ramps.dart';
import 'package:spacetime_portfolio/scene/pixel_art/crossfade.dart';
import 'package:spacetime_portfolio/scene/pixel_art/hole_layer_ramps.dart';
import 'package:spacetime_portfolio/scene/pixel_art/pixel_art_table.dart';
import 'package:spacetime_portfolio/scene/pixel_art/sky/sky_look.dart';
import 'package:spacetime_portfolio/scene/pixel_art/sky/sky_textures.dart';
import 'package:spacetime_portfolio/space/system/system.dart';

// The site bakes the nebula, computes the art color tables and the crossfade's
// masks at load. An error there would show only in the browser, so these
// tests run that code.
void main() {
  testWidgets('the nebula bakes two rows of three faces, with empty sky and '
      'clouds, cold and warm', (tester) async {
    await tester.runAsync(() async {
      final program = await FragmentProgram.fromAsset(skyTexturesAsset);
      final sky = SkyTextures.bake(program, seed: nebulaSeed, ramps: skyRamps);
      addTearDown(sky.dispose);
      expect(sky.image.width, 3 * sky.cells);
      expect(sky.image.height, 2 * sky.cells);
      final pixels = (await sky.image.toByteData())!.buffer.asUint8List();
      // Red is the density, and green is the warmth.
      final densities = [for (var i = 0; i < pixels.length; i += 4) pixels[i]];
      final warmths = [for (var i = 1; i < pixels.length; i += 4) pixels[i]];
      // Well below the first tone, and well into the lightest one, so that
      // a small change of the tones does not break the test.
      expect(densities, contains(lessThan(0.05 * 255)));
      expect(densities, contains(greaterThan(0.7 * 255)));
      expect(warmths, contains(lessThan(128)));
      expect(warmths, contains(greaterThanOrEqualTo(128)));
      expect(sky.ramps.width, skyToneCount);
      expect(sky.ramps.height, 2);
    });
  });

  testWidgets('each body has a table of its own art colors', (tester) async {
    await tester.runAsync(() async {
      final tables = await PixelArtTables.compute(
        holeLayer: holeLayerRamps,
        bodies: bodyRamps,
      );
      addTearDown(tables.dispose);
      for (final MapEntry(key: id, value: body) in bodies.entries) {
        expect(
          tables.ofBody(body.look),
          isNot(same(tables.holeLayer)),
          reason: '$id',
        );
      }
    });
  });

  testWidgets('the masks of the crossfade compute without an error', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final crossfade = await Crossfade.compute();
      crossfade.dispose();
    });
  });
}
