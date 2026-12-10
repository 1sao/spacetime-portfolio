import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../scene/softness/section_softness.dart';
import '../space/scene_softness.dart';

class SoftnessControls extends ConsumerWidget {
  const SoftnessControls({super.key});

  static const double _minScale = 0.1;
  static const double _maxBlur = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final softnessNotifier = ref.watch(sectionSoftnessProvider);
    return ValueListenableBuilder(
      valueListenable: softnessNotifier,
      builder: (_, softness, _) {
        final SceneSoftness(:scale, :blur) = softness;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Section scale ${(scale * 100).round()}%'),
            Slider(
              value: scale,
              min: _minScale,
              onChanged: (value) =>
                  softnessNotifier.value = softness.copyWith(scale: value),
            ),
            Text('Section blur ${blur.toStringAsFixed(1)} drawn px'),
            Slider(
              value: blur,
              max: _maxBlur,
              onChanged: (value) =>
                  softnessNotifier.value = softness.copyWith(blur: value),
            ),
          ],
        );
      },
    );
  }
}
