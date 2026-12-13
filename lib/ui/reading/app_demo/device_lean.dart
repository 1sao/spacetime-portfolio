import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math_64.dart' show Vector2;

import '../../../scene/scene_clock.dart';
import '../../../scene/shots/cursor_position.dart';
import '../../../space/easing.dart';
import '../../../space/scroll/follow_cursor_shot_decorator.dart';
import '../../../viewport/motion.dart';
import 'device_frame.dart';

/// The lean of the device that [device] holds. It follows the mouse cursor
/// at each tick of the scene's clock, and stays still while the cursor is
/// over the device, so that the app's buttons do not move under it. With no
/// cursor or with reduced motion, it goes back to [noLean].
ValueListenable<DeviceLean> useDeviceLean(
  WidgetRef ref, {
  required GlobalKey device,
}) {
  final clock = ref.watch(sceneClockProvider);
  final cursor = ref.watch(cursorPositionProvider);
  final isMotionReduced = ref.watch(isMotionReducedProvider);
  final window = MediaQuery.sizeOf(useContext());
  final lean = useValueNotifier(noLean);
  useEffect(() {
    var target = Vector2.zero();
    var eased = Vector2(lean.value.turn, lean.value.tilt);
    var lastElapsedSeconds = clock.value.elapsedSeconds;
    void follow() {
      final elapsedSeconds = clock.value.elapsedSeconds;
      final seconds = elapsedSeconds - lastElapsedSeconds;
      lastElapsedSeconds = elapsedSeconds;
      final box = device.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final deviceRect = MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
      final pointer = switch (cursor.value) {
        final fraction? when !isMotionReduced => Offset(
          fraction.x * window.width,
          fraction.y * window.height,
        ),
        _ => null,
      };
      if (pointer == null) {
        target = Vector2.zero();
      } else if (!deviceRect.contains(pointer)) {
        final fromDevice = pointer - deviceRect.center;
        target = Vector2(
          -(2 * fromDevice.dx / window.width).clamp(-1.0, 1.0),
          (2 * fromDevice.dy / window.height).clamp(-1.0, 1.0),
        )..scale(_maxLean);
      }
      eased = isMotionReduced
          ? target
          : eased.approached(
              target,
              seconds: seconds,
              halfLifeSeconds: cursorFollowHalfLifeSeconds,
            );
      lean.value = (turn: eased.x, tilt: eased.y);
    }

    clock.addListener(follow);
    return () => clock.removeListener(follow);
  }, [clock, cursor, isMotionReduced, window, device]);
  return lean;
}

/// The lean, in radians on each axis, toward a cursor half of the window's
/// size or more away from the device's middle.
const _maxLean = 0.03;
