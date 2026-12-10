import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'scene_detail.dart';

final sceneDetailPreferenceProvider =
    NotifierProvider<SceneDetailPreferenceNotifier, SceneDetail?>(
      SceneDetailPreferenceNotifier.new,
    );

/// The scene detail that the debug panel sets, or null to let the scene
/// choose.
class SceneDetailPreferenceNotifier extends Notifier<SceneDetail?> {
  @override
  SceneDetail? build() => null;

  set detail(SceneDetail? detail) => state = detail;
}
