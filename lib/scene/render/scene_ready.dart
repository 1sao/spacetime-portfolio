import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'scene_assets.dart';

// TODO: With the LOD shaders, make it true only once they have compiled. On
// Direct3D, the first draw compiles the shader, which can freeze the page.
final isSceneReadyProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(sceneShadersProvider).hasValue,
);
