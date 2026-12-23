import 'package:flutter/widgets.dart';

/// Focuses a control and scrolls it into view, up or down. Flutter's default
/// scrolls only down for Tab and only up for Shift+Tab.
class ScrollIntoViewTraversalPolicy extends ReadingOrderTraversalPolicy {
  ScrollIntoViewTraversalPolicy()
    : super(
        requestFocusCallback:
            (node, {alignmentPolicy, alignment, duration, curve}) {
              node.requestFocus();
              for (final edge in const <ScrollPositionAlignmentPolicy>[
                .keepVisibleAtEnd,
                .keepVisibleAtStart,
              ]) {
                Scrollable.ensureVisible(node.context!, alignmentPolicy: edge);
              }
            },
      );
}
