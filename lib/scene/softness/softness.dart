import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../browser/web_kit.dart';
import '../../space/scene_softness.dart';
import '../pixel_art/pixel_art.dart';

// WebKit stops the page for over 100 ms for each new size of blur or scale,
// and a change of softness passes through many of them.
//
// Pixel art has no blur, and its layer scales up without filtering.
final canSoftenSceneProvider = Provider<bool>(
  (ref) =>
      !ref.watch(isWebKitProvider) ||
      ref.watch(pixelArtProvider.select((pixelArt) => pixelArt != null)),
);

final defaultSceneSoftnessProvider = Provider<ValueNotifier<SceneSoftness>>((
  ref,
) {
  final softness = ValueNotifier(
    const bool.fromEnvironment('SOFT_SCENE')
        ? SceneSoftness.soft
        : SceneSoftness.sharp,
  );
  ref.onDispose(softness.dispose);
  return softness;
});

extension SoftSceneFilter on SceneSoftness {
  /// Blurs the scene drawn small, and scales it up to the screen.
  ImageFilter get filter {
    final enlargement = 1 / scale;
    final shift = -border * enlargement;
    final matrix = Matrix4.identity()
      ..translateByDouble(shift, shift, 0, 1)
      ..scaleByDouble(enlargement, enlargement, 1, 1);
    return ImageFilter.compose(
      outer: ImageFilter.matrix(
        matrix.storage,
        filterQuality: FilterQuality.low,
      ),
      inner: ImageFilter.blur(
        sigmaX: blur,
        sigmaY: blur,
        tileMode: TileMode.clamp,
      ),
    );
  }
}
