import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/scene_softness.dart';

final canSoftenSceneProvider = Provider<bool>((ref) => true);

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
