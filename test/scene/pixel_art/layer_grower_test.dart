import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/pixel_art/art_pixel_grid.dart';
import 'package:spacetime_portfolio/scene/pixel_art/layer_grower.dart';
import 'package:spacetime_portfolio/scene/render/shader/image_of_pixels.dart';

import '../../drawn_pixels.dart';

void main() {
  /// The colors across the screen after [grower] draws a layer of three gray
  /// art pixels, 40, 200 and 40, moved right by [moved] logical pixels. An art
  /// pixel is four device pixels wide.
  Future<List<int>> drawnBy(
    LayerGrower Function(FragmentProgram program) grower, {
    required double moved,
    required double pixelRatio,
  }) async {
    final program = await FragmentProgram.fromAsset(grownLayerAsset);
    // At one device pixel for each art pixel, this shader draws its image as it
    // is, so it can stand in for a layer's shader.
    final layerShader = program.fragmentShader()
      // Set each uniform, because one that is not set has a random value.
      ..getUniformVec2('uImageOrigin').set(0, 0)
      ..getUniformVec2('uImageSize').set(3, 1)
      ..getUniformFloat('uDevicePixelsPerArtPixel').set(1)
      ..setImageSampler(
        0,
        await imageOfPixels(
          Uint32List.fromList([0xFF282828, 0xFFC8C8C8, 0xFF282828]),
          width: 3,
          height: 1,
        ),
      );
    final grid = ArtPixelGrid(
      devicePixelsPerArtPixel: 4,
      pixelRatio: pixelRatio,
    );
    final middleOfArtPixel = const Offset(0.5, 0.5) / grid.scale;
    final pixels = await drawnPixels(
      const Size(12, 1),
      (canvas) => grower(program).draw(
        canvas..scale(pixelRatio),
        grid.snap(middleOfArtPixel + Offset(moved, 0)),
        const [Rect.fromLTWH(0, 0, 3, 1)],
        layerShader,
      ),
    );
    return [for (var x = 0; x < 12; x++) pixels.getUint8(4 * x)];
  }

  testWidgets('a smooth move by part of a device pixel blends colors only '
      'where art pixels meet', (tester) async {
    await tester.runAsync(() async {
      expect(await drawnBy(SmoothGrower.new, moved: 0.25, pixelRatio: 1), [
        ...[40, 40, 40, 40],
        ...[160, 200, 200, 200],
        ...[80, 40, 40, 40],
      ]);
    });
  });

  for (final (:name, :moved, :pixelRatio) in [
    (name: 'without a move', moved: 0.0, pixelRatio: 1.0),
    (name: 'moved by a whole device pixel', moved: 0.8, pixelRatio: 1.25),
    (name: 'at a pixel ratio of 2', moved: 0.2, pixelRatio: 2.0),
  ]) {
    testWidgets('$name, both growers draw the same', (tester) async {
      await tester.runAsync(() async {
        expect(
          await drawnBy(SmoothGrower.new, moved: moved, pixelRatio: pixelRatio),
          await drawnBy(
            (_) => const WholePixelGrower(),
            moved: moved,
            pixelRatio: pixelRatio,
          ),
        );
      });
    });
  }
}
