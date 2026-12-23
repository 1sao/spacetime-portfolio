import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import 'camera_sliders.dart';
import 'fps_counter.dart';
import 'scene_detail_control.dart';

const hasDebugPanel = bool.fromEnvironment(
  'DEBUG_PANEL',
  defaultValue: kDebugMode,
);

class DebugPanel extends HookWidget {
  const DebugPanel({super.key});

  static const double _width = 280;

  @override
  Widget build(BuildContext context) {
    final offset = useState(Offset.zero);
    return Padding(
      padding: .only(left: offset.value.dx, top: offset.value.dy),
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.6),
        // Scroll the controls when they are taller than the window.
        child: SingleChildScrollView(
          child: Padding(
            padding: const .symmetric(horizontal: 6, vertical: 2),
            child: SizedBox(
              width: _width,
              child: DefaultTextStyle.merge(
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .stretch,
                  children: [
                    MouseRegion(
                      cursor: SystemMouseCursors.move,
                      child: GestureDetector(
                        behavior: .opaque,
                        onPanUpdate: (drag) {
                          final dragged = offset.value + drag.delta;
                          offset.value = Offset(
                            math.max(0, dragged.dx),
                            math.max(0, dragged.dy),
                          );
                        },
                        child: const FpsCounter(),
                      ),
                    ),
                    const SceneDetailControl(),
                    const CameraSliders(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
