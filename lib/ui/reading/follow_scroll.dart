import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../utils/coerce.dart';

/// Keeps [child] in view while the page scrolls past a [Row], down to the
/// row's bottom. Must be a direct child of the [Row], at its top. A child
/// taller than the window scrolls with the page.
class FollowScroll extends SingleChildRenderObjectWidget {
  const FollowScroll({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFollowScroll(
    Scrollable.of(context).position,
    MediaQuery.sizeOf(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderFollowScroll)
        ..scrollPosition = Scrollable.of(context).position
        ..windowSize = MediaQuery.sizeOf(context);
}

class _RenderFollowScroll extends RenderProxyBox {
  _RenderFollowScroll(this._scrollPosition, this._windowSize);

  static const _maxGapAbove = 72.0;

  ScrollPosition _scrollPosition;
  set scrollPosition(ScrollPosition value) {
    if (value == _scrollPosition) return;
    if (attached) {
      _scrollPosition.removeListener(_onScroll);
      value.addListener(_onScroll);
    }
    _scrollPosition = value;
    _markNeedsShift();
  }

  Size _windowSize;
  set windowSize(Size value) {
    if (value == _windowSize) return;
    _windowSize = value;
    _markNeedsShift();
  }

  double _childShift = 0;

  double _calculateChildShift() {
    final spareWindowHeight = _windowSize.height - size.height;
    if (spareWindowHeight < 0) return 0;
    final gapAbove = (spareWindowHeight / 2).coerceAtMost(_maxGapAbove);
    final row = parent! as RenderBox;
    final offsetWithRowAtTop = RenderAbstractViewport.of(row)
        .getOffsetToReveal(row, 0)
        .offset;
    final maxChildShift = (row.size.height - size.height).coerceAtLeast(0);
    return (_scrollPosition.pixels - offsetWithRowAtTop + gapAbove).clamp(
      0,
      maxChildShift,
    );
  }

  void _onScroll() {
    final childShift = _calculateChildShift();
    if (childShift == _childShift) return;
    _childShift = childShift;
    _markNeedsShift();
  }

  void _markNeedsShift() {
    markNeedsCompositedLayerUpdate();
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _scrollPosition.addListener(_onScroll);
  }

  @override
  void detach() {
    _scrollPosition.removeListener(_onScroll);
    super.detach();
  }

  // Draw the child in a layer of its own, and move only that layer. Without
  // this, each scroll step paints the whole reading screen again.
  @override
  bool get isRepaintBoundary => true;

  @override
  OffsetLayer updateCompositedLayer({
    required covariant TransformLayer? oldLayer,
  }) {
    _childShift = _calculateChildShift();
    return (oldLayer ?? TransformLayer())
      ..transform = Matrix4.translationValues(0, _childShift, 0);
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) =>
      transform.translateByDouble(0, _childShift, 0, 1);

  // Do not check this box's size, because the child can be drawn below it.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: Offset(0, _childShift),
        position: position,
        hitTest: (result, position) =>
            child!.hitTest(result, position: position),
      );
}
