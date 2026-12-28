import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/framing/focal_lengths.dart';
import 'package:spacetime_portfolio/scene/pixel_art/layer_grower.dart';
import 'package:spacetime_portfolio/scene/pixel_art/sky/sky_layer.dart';
import 'package:spacetime_portfolio/scene/render/looks.dart';
import 'package:spacetime_portfolio/space/camera/camera.dart';
import 'package:spacetime_portfolio/space/clocks.dart';
import 'package:spacetime_portfolio/space/frame_snapshot.dart';
import 'package:vector_math/vector_math_64.dart' show Vector2, Vector3;

import '../../blank_scene.dart';

void main() {
  testWidgets('a resize within a width class keeps the stars', (tester) async {
    await tester.runAsync(() async {
      final textures = blankSceneTextures();
      addTearDown(textures.dispose);
      final layer = SkyLayer(
        await FragmentProgram.fromAsset(skyLayerAsset),
        const HoleLook(),
        path: textures.hole.path,
        sky: textures.sky,
        grower: const WholePixelGrower(),
      );
      addTearDown(layer.dispose);

      const before = Screen(width: 1300, height: 800);
      // Narrower, which zooms the sky out, so every star stays in view.
      const after = Screen(width: 1240, height: 800);
      final starsBefore = await layer.starPixelsOn(before);
      final starsAfter = await layer.starPixelsOn(after);
      final zoom =
          FocalLengths.of(after).stations / FocalLengths.of(before).stations;

      final moved = starsBefore.where((star) {
        final expected = (star - before.middle) * zoom + after.middle;
        return !starsAfter.any(
          (other) => other.distanceTo(expected) < _maxDistance,
        );
      });
      expect(starsBefore.length, greaterThan(50));
      expect(moved, isEmpty);
    });
  });
}

/// In pixels. A star keeps its size in pixels as the sky zooms, so its
/// outer pixels are a little off.
const _maxDistance = 2.5;

extension on Screen {
  Vector2 get middle => Vector2(width / 2, height / 2);
}

extension on SkyLayer {
  /// The pixels with a star, in a view away from the hole on [screen].
  Future<List<Vector2>> starPixelsOn(Screen screen) async {
    final focalLengths = FocalLengths.of(screen);
    final frame = FrameSnapshot(
      elapsedSeconds: 0,
      clocks: const Clocks(scrollTime: 0),
      screen: screen,
      camera: Camera.lookingAt(
        Vector3(0, 0, 100),
        from: Vector3(0, 0, 50),
        focalLength: focalLengths.stations,
      ),
      bodies: const [],
      config: FrameConfig(skyFocalLength: focalLengths.sky),
    );
    final recorder = PictureRecorder();
    paint(
      Canvas(recorder),
      frame,
      fullSizeGrid,
      parts: [Rect.fromLTWH(0, 0, screen.width, screen.height)],
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      screen.width.toInt(),
      screen.height.toInt(),
    );
    picture.dispose();
    final pixels = (await image.toByteData())!;
    image.dispose();
    return [
      for (var y = 0; y < screen.height; y++)
        for (var x = 0; x < screen.width; x++)
          if (pixels.redAt(y * screen.width.toInt() + x) > 0)
            Vector2(x + 0.5, y + 0.5),
    ];
  }
}

extension on ByteData {
  int redAt(int pixel) => getUint8(pixel * 4);
}
