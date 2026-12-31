import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

extension ShowsBox on ScrollPosition {
  /// Whether any part of the [box] is in view. The box must be in the scroll
  /// view of this position.
  bool shows(RenderBox box) {
    final viewport = RenderAbstractViewport.of(box);
    final top = viewport.getOffsetToReveal(box, 0).offset;
    final bottom =
        viewport.getOffsetToReveal(box, 1).offset + viewportDimension;
    return top < pixels + viewportDimension && bottom > pixels;
  }
}
