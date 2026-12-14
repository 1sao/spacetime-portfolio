import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math_64.dart' show Vector2;

import '../../../scene/scene_clock.dart';
import '../../../scene/shots/cursor_position.dart';
import '../../../space/easing.dart';
import '../../../viewport/motion.dart';
import 'device_frame.dart';

/// Leans the device that [deviceKey] holds toward the mouse cursor. Holds the
/// lean while the cursor is over the device, because the app's buttons would
/// move under it. With no cursor or with reduced motion, the device goes back
/// to [noLean].
ValueListenable<DeviceLean> useDeviceLean(
  WidgetRef ref, {
  required GlobalKey deviceKey,
}) {
  final clock = ref.watch(sceneClockProvider);
  final cursor = ref.watch(cursorPositionProvider);
  final isMotionReduced = ref.watch(isMotionReducedProvider);
  final window = MediaQuery.sizeOf(useContext());
  final lean = useValueNotifier(noLean);
  useEffect(() {
    var lastElapsedSeconds = clock.value.elapsedSeconds;
    void follow() {
      final elapsedSeconds = clock.value.elapsedSeconds;
      final seconds = elapsedSeconds - lastElapsedSeconds;
      lastElapsedSeconds = elapsedSeconds;
      final box = deviceKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final deviceRect = MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
      if (!deviceRect.overlaps(Offset.zero & window)) return;
      final pointer = switch (cursor.value) {
        final fraction? when !isMotionReduced => Offset(
          fraction.x * window.width,
          fraction.y * window.height,
        ),
        _ => null,
      };
      if (pointer != null && deviceRect.contains(pointer)) return;
      final target = pointer == null
          ? noLean
          : _leanToward(pointer - deviceRect.center, window: window);
      lean.value = isMotionReduced
          ? noLean
          : lean.value.approached(target, seconds: seconds);
    }

    clock.addListener(follow);
    return () => clock.removeListener(follow);
  }, [clock, cursor, isMotionReduced, window, deviceKey]);
  return lean;
}

/// The lean toward a cursor that is [fromDevice] away from the device's middle.
DeviceLean _leanToward(Offset fromDevice, {required Size window}) => (
  turn: -_maxLean * (2 * fromDevice.dx / window.width).clamp(-1.0, 1.0),
  tilt: _maxLean * (2 * fromDevice.dy / window.height).clamp(-1.0, 1.0),
);

extension on DeviceLean {
  DeviceLean approached(DeviceLean target, {required double seconds}) {
    final targetVector = target.vector;
    final next = vector.approached(
      targetVector,
      seconds: seconds,
      halfLifeSeconds: _halfLifeSeconds,
    );
    // End the move at a gap too small to see. Without this, the device
    // repaints for many seconds after it seems to stop.
    return next.distanceTo(targetVector) < _endGap
        ? target
        : (turn: next.x, tilt: next.y);
  }

  Vector2 get vector => Vector2(turn, tilt);
}

/// The lean, in radians on each axis, toward a cursor half of the window's
/// size or more away from the device's middle.
const _maxLean = 0.08;

/// How quickly a device follows the cursor.
const _halfLifeSeconds = 0.2;

/// In radians.
const _endGap = 1e-4;
