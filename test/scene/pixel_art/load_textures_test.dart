import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/pixel_art/body_ramps.dart';
import 'package:spacetime_portfolio/scene/pixel_art/crossfade.dart';
import 'package:spacetime_portfolio/scene/pixel_art/hole_layer_ramps.dart';
import 'package:spacetime_portfolio/scene/pixel_art/pixel_art_table.dart';
import 'package:spacetime_portfolio/scene/pixel_art/ramp.dart';
import 'package:spacetime_portfolio/scene/pixel_art/sky/nebula.dart';
import 'package:spacetime_portfolio/space/system/system.dart';

// The site computes the nebula, the art color tables and the crossfade's
// masks at load. An error there would show only in the browser, so these
// tests run that code.
void main() {
  testWidgets('the nebula bakes into an image of the sky in two rows of '
      'three faces', (tester) async {
    await tester.runAsync(() async {
      final sky = await Nebula.compute().toImage(
        ramps: skyRamps,
        lightToStore: (color) => color.withoutPixelArtContrastAndSaturation,
      );
      addTearDown(sky.dispose);
      expect(sky.image.width, 3 * sky.cells);
      expect(sky.image.height, 2 * sky.cells);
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
