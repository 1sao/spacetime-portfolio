import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../telemetry/error_reporter.dart';
import '../scene_renderer_provider.dart';
import 'next_drawn_frame.dart'
    if (dart.library.js_interop) 'next_drawn_frame_web.dart';
import 'scene_detail.dart';

final isSceneShownProvider = NotifierProvider.autoDispose
    .family<SceneShownNotifier, bool, SceneDetail>(SceneShownNotifier.new);

/// Whether the scene is shown with at least [detail]: whether the first frame
/// after its renderer loads or fails is drawn. That frame compiles the GPU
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
    try {
      await nextDrawnFrame();
    } on TimeoutException catch (error, stackTrace) {
      if (!ref.mounted) return;
      ref.read(errorReporterProvider).report(error, stackTrace);
    }
    if (ref.mounted) state = true;
  }
}
