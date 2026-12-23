import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import 'scroll_into_view_traversal_policy.dart';

/// Without this, the first Tab focuses the whole [SelectionArea] and scrolls
/// the page to its end.
class TabSkippedSelectionArea extends HookWidget {
  const TabSkippedSelectionArea({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(
    policy: useMemoized(_SkipPlatformViewsPolicy.new),
    child: SelectionArea(
      focusNode: useFocusNode(skipTraversal: true),
      child: child,
    ),
  );
}

/// On the web, [SelectionArea] puts a focusable platform view under its child,
/// for the browser's context menu.
class _SkipPlatformViewsPolicy extends ScrollIntoViewTraversalPolicy {
  @override
  Iterable<FocusNode> sortDescendants(
    Iterable<FocusNode> descendants,
    FocusNode currentNode,
  ) => super.sortDescendants(
    descendants.where((node) => !node.isInPlatformView),
    currentNode,
  );
}

extension on FocusNode {
  bool get isInPlatformView =>
      context?.findAncestorWidgetOfExactType<HtmlElementView>() != null;
}
