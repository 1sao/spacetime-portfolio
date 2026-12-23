import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

/// Lets Tab go on from the page's last link to the browser's own controls,
/// as on other websites. Without this, Tab starts over in the page.
class PageFocusScope extends HookWidget {
  const PageFocusScope({
    super.key,
    required this.onTabPastEnd,
    required this.child,
  });

  final VoidCallback onTabPastEnd;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final node = useFocusScopeNode()..traversalEdgeBehavior = .leaveFlutterView;
    return Actions(
      actions: {NextFocusIntent: _NextFocusAction(onTabPastEnd: onTabPastEnd)},
      child: FocusScope(node: node, child: child),
    );
  }
}

class _NextFocusAction extends NextFocusAction {
  _NextFocusAction({required this.onTabPastEnd});

  final VoidCallback onTabPastEnd;

  @override
  bool invoke(NextFocusIntent intent) {
    final hasNextControl = super.invoke(intent);
    if (!hasNextControl) onTabPastEnd();
    return hasNextControl;
  }
}
