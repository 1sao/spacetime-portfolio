import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../space/scene_softness.dart';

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

extension SoftSceneRect on Rect {
  /// Maps this rectangle from the scene's logical pixels to those of the
  /// scene drawn with [softness], smaller by its border on each side: the
  /// blur reads that far into it.
  Rect offset(SceneSoftness softness) {
    final SceneSoftness(:scale, :border) = softness;
    return (topLeft * scale & size * scale)
        .shift(Offset(border, border))
        .deflate(border);
  }
}

extension SoftSceneFilter on SceneSoftness {
  /// Blurs the scene drawn small, and scales it up to the window.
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
