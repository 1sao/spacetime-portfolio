import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

/// Puts a line break between the texts in [child] when the visitor copies
/// them. Without this, a [SelectionArea] joins them with nothing in between:
/// "One paragraph.Another paragraph".
///
/// If the [SelectionArea] contains a scroll view, put this inside the scroll
/// view. Outside it, this adds no line breaks, because the scroll view has
/// already joined the texts.
class LineBreakSelection extends HookWidget {
  const LineBreakSelection({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final delegate = useMemoized(_LineBreakSelectionDelegate.new);
    useEffect(() => delegate.dispose, [delegate]);
    return SelectionContainer(delegate: delegate, child: child);
  }
}

class _LineBreakSelectionDelegate extends StaticSelectionContainerDelegate {
  @override
  SelectedContent? getSelectedContent() {
    final texts = [
      for (final selectable in selectables)
        if (selectable.getSelectedContent()?.plainText case final text?
            when text.isNotEmpty)
          text,
    ];
    return texts.isEmpty ? null : SelectedContent(plainText: texts.join('\n'));
  }
}
