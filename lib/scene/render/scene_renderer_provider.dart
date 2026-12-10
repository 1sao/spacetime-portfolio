import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'layered_scene_renderer.dart';
import 'loading/scene_detail.dart';
import 'scene_renderer.dart';

final sceneRendererProvider = Provider.autoDispose<AsyncValue<SceneRenderer>>((
  ref,
) {
  final detail = ref.watch(sceneDetailProvider);
  final renderer = ref.watch(layeredSceneRendererProvider(detail));
  // If the bodies fail to load, the scene shows the hole alone.
  if (renderer.hasError) return ref.watch(layeredSceneRendererProvider(.hole));
  return renderer;
});
