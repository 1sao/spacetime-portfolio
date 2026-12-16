import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'fps_counter.dart';
import 'pixel_art_controls.dart';
import 'scene_detail_control.dart';
import 'softness_controls.dart';

const hasDebugPanel = bool.fromEnvironment(
  'DEBUG_PANEL',
  defaultValue: kDebugMode,
);

class DebugPanel extends StatelessWidget {
  const DebugPanel({super.key});

  static const double _width = 200;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black.withValues(alpha: 0.6),
    // Scroll the controls when they are taller than the window.
    child: SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: SizedBox(
          width: _width,
          child: DefaultTextStyle.merge(
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FpsCounter(),
                PixelArtControls(),
                SoftnessControls(),
                SceneDetailControl(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
