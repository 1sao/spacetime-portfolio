import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../scene_renderer_provider.dart';
import 'scene_detail.dart';

final isSceneShownProvider = NotifierProvider.autoDispose
    .family<SceneShownNotifier, bool, SceneDetail>(SceneShownNotifier.new);

/// Whether the scene is shown with at least [detail]: whether the first frame
/// after its renderer loads or fails has ended. That frame compiles the GPU
/// programs, which can stop the page for seconds. If the full scene fails to
/// load, the hole is drawn, but it counts as [SceneDetail.full].
class SceneShownNotifier extends Notifier<bool> {
  SceneShownNotifier(this.detail);

  final SceneDetail detail;

  @override
  bool build() {
    ref.listen(
      sceneRendererProvider,
      (_, _) => _markShownAfterFrame(),
      fireImmediately: true,
    );
    // If the full scene fails, the renderer stays the hole's, so only the
    // detail changes.
    ref.listen(sceneDetailProvider, (_, _) => _markShownAfterFrame());
    return false;
  }

  Future<void> _markShownAfterFrame() async {
    if (ref.read(sceneRendererProvider).isLoading || stateOrNull == true) {
      return;
    }
    if (ref.read(sceneDetailProvider).index < detail.index) return;
    await SchedulerBinding.instance.endOfFrame;
    if (ref.mounted) state = true;
  }
}
