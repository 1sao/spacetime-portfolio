import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../scene/render/loading/scene_detail.dart';
import '../scene/render/loading/scene_detail_preference.dart';

class SceneDetailControl extends ConsumerWidget {
  const SceneDetailControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(sceneDetailPreferenceProvider);
    return SegmentedButton<SceneDetail?>(
      segments: [
        const ButtonSegment(value: null, label: Text('auto')),
        for (final detail in SceneDetail.values)
          ButtonSegment(value: detail, label: Text(detail.name)),
      ],
      selected: {preference},
      showSelectedIcon: false,
      onSelectionChanged: (selection) =>
          ref.read(sceneDetailPreferenceProvider.notifier).detail =
              selection.single,
    );
  }
}
