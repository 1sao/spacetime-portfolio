import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/body_titles/title_reveal_style.dart';

class TitleRevealControl extends ConsumerWidget {
  const TitleRevealControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = ref.watch(titleRevealStyleProvider);
    return Row(
      children: [
        const Text('Title reveal '),
        Expanded(
          child: DropdownButton<TitleRevealStyle>(
            value: style,
            isExpanded: true,
            isDense: true,
            dropdownColor: Colors.black,
            style: const TextStyle(color: Colors.white, fontSize: 12),
            items: [
              for (final style in TitleRevealStyle.values)
                DropdownMenuItem(value: style, child: Text(style.name)),
            ],
            onChanged: (style) {
              if (style != null) {
                ref.read(titleRevealStyleProvider.notifier).style = style;
              }
            },
          ),
        ),
      ],
    );
  }
}
