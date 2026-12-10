import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../layered_scene_renderer.dart';
import 'scene_detail_preference.dart';
import 'shader_precompiler.dart';

final sceneDetailProvider = NotifierProvider<SceneDetailNotifier, SceneDetail>(
  SceneDetailNotifier.new,
);

/// The scene's detail. Where the shaders need precompiling, it starts at
/// [SceneDetail.hole], and becomes [SceneDetail.full] when the bodies'
/// renderer loads or fails. A pick in the debug panel replaces it.
class SceneDetailNotifier extends Notifier<SceneDetail> {
  @override
  SceneDetail build() {
    final preference = ref.watch(sceneDetailPreferenceProvider);
    if (preference != null) return preference;
    final precompiler = ref.watch(shaderPrecompilerProvider);
    if (!precompiler.isNeeded) return .full;
    unawaited(_upgrade(ref, precompiler));
    return .hole;
  }

  /// The notifier's own ref is the newest build's, which stays mounted after a
  /// rebuild.
  Future<void> _upgrade(Ref buildRef, ShaderPrecompiler precompiler) async {
    await precompiler.whenCompiled(.full);
    if (!buildRef.mounted) return;
    // Loads the renderer first, so no frame is blank after the switch.
    final renderer = buildRef.listen(
      layeredSceneRendererProvider(.full),
      (_, _) {},
    );
    try {
      await buildRef.read(layeredSceneRendererProvider(.full).future);
    } catch (_) {
      // The scene's renderer falls back to the hole.
    }
    if (buildRef.mounted) state = .full;
    renderer.close();
  }
}

/// How much of the scene is drawn. The full scene takes longer to compile.
enum SceneDetail {
  /// The hole and the sky, without the bodies.
  hole,

  /// The hole, the sky and the bodies.
  full,
}
