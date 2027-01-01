import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../scene/frame_loop.dart';
import '../../../space/frame_snapshot.dart';
import 'key_render_box.dart';

/// Calls [onMove] with the center of the hole, from the top left corner of the
/// widget with [key], on each frame of the scene that shows the widget.
void useHolePosition(
  WidgetRef ref,
  GlobalKey key, {
  required bool isEnabled,
  required ValueChanged<Offset> onMove,
}) {
  final frame = ref.watch(frameSnapshotListenableProvider);
  useEffect(() {
    if (!isEnabled) return null;
    void findHole() {
      final box = key.renderBox;
      if (box == null || !box.hasSize) return;
      final FrameSnapshot(:camera, :screen) = frame.value;
      final hole = camera.project(.zero(), screen);
      if (hole == null) return;
      final boxOnScreen = box.localToGlobal(Offset.zero) & box.size;
      if (boxOnScreen.bottom < 0 || boxOnScreen.top > screen.height) return;
      onMove(Offset(hole.x, hole.y) - boxOnScreen.topLeft);
    }

    frame.addListener(findHole);
    WidgetsBinding.instance.addPostFrameCallback((_) => findHole());
    return () => frame.removeListener(findHole);
  }, [frame, isEnabled, onMove]);
}
