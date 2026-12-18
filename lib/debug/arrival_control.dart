import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../scene/shots/arrival_style.dart';
import '../scene/shots/shot_decorators_provider.dart';

/// Picks the arrival's camera move, and plays the arrival again on the
/// Landing.
class ArrivalControl extends ConsumerWidget {
  const ArrivalControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: .stretch,
    children: [
      SegmentedButton<ArrivalStyle>(
        segments: [
          for (final style in ArrivalStyle.values)
            ButtonSegment(value: style, label: Text(style.name)),
        ],
        selected: {ref.watch(arrivalStyleProvider)},
        showSelectedIcon: false,
        onSelectionChanged: (selection) =>
            ref.read(arrivalStyleProvider.notifier).style = selection.single,
      ),
      TextButton(
        // New decorators start the arrival from its beginning.
        onPressed: () => ref.invalidate(shotDecoratorsProvider),
        child: const Text('Replay arrival'),
      ),
    ],
  );
}
