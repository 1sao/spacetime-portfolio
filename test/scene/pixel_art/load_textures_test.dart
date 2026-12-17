import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/pixel_art/crossfade.dart';
import 'package:spacetime_portfolio/scene/pixel_art/nebula.dart';
import 'package:spacetime_portfolio/scene/pixel_art/pixel_art.dart';
import 'package:spacetime_portfolio/scene/pixel_art/pixel_art_table.dart';
import 'package:spacetime_portfolio/scene/pixel_art/ramps.dart';
import 'package:spacetime_portfolio/space/system/system.dart';

// The site computes the nebula, the art color tables and the crossfade's
// masks at load. An error there would show only in the browser, so these
// tests run that code.
void main() {
  testWidgets('the nebula bakes into an image of the sky in two rows of '
      'three faces', (tester) async {
    await tester.runAsync(() async {
      final sky = await Nebula.compute().toImage(
        ramps: nebulaRamps,
        change: (color) => color.withoutPixelArtContrastAndSaturation,
      );
      addTearDown(sky.dispose);
      expect(sky.image.width, 3 * sky.cells);
      expect(sky.image.height, 2 * sky.cells);
    });
  });

  testWidgets('each body has a table of its own art colors', (tester) async {
    await tester.runAsync(() async {
      final tables = await PixelArtTables.compute();
      addTearDown(tables.dispose);
      for (final MapEntry(key: id, value: body) in bodies.entries) {
        expect(
          tables.ofBody(body.look),
          isNot(same(tables.scene)),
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
