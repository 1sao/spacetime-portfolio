import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lets the children of the [child] take the pointer outside the child's
/// bounds. Without this, the visitor wouldn't be able to grab a logo in the
/// panel's margins.
///
/// This works only inside the bounds of the widgets around this one.
class OverflowHitArea extends SingleChildRenderObjectWidget {
  const OverflowHitArea({super.key, required Widget super.child});

  @override
  RenderProxyBox createRenderObject(BuildContext context) =>
      _RenderOverflowHitArea();
}

class _RenderOverflowHitArea extends RenderProxyBox {
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!child!.hitTestChildren(result, position: position)) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}
