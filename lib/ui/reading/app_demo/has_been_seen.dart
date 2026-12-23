import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

/// Whether the visitor has seen the widget with [key], which must be in the
/// same scroll view as the caller. Turns true after almost all of the widget
/// stays in view for [_minSeenTime], and then stays true. A widget taller than
/// the view counts as in view while it almost fills the view.
bool useHasBeenSeen(GlobalKey key) {
  final hasBeenSeen = useState(false);
  final context = useContext();
  final position = Scrollable.of(context).position;
  final windowSize = MediaQuery.sizeOf(context);
  // TODO: Wait until the loading notice is gone, once a link such as /#work
  // opens the page at a section.
  useEffect(() {
    if (hasBeenSeen.value) return null;
    Timer? seenTimer;
    void startOrStopTimer() {
      final box = key.currentContext?.findRenderObject() as RenderBox?;
      if (box != null && position.isInView(box)) {
        seenTimer ??= Timer(_minSeenTime, () => hasBeenSeen.value = true);
      } else {
        seenTimer?.cancel();
        seenTimer = null;
      }
    }

    position.addListener(startOrStopTimer);
    // Check once after layout, because the widget can be in view without a
    // scroll: when it is built, or when the window changes its size.
    WidgetsBinding.instance.addPostFrameCallback((_) => startOrStopTimer());
    return () {
      position.removeListener(startOrStopTimer);
      seenTimer?.cancel();
    };
  }, [position, windowSize, hasBeenSeen.value]);
  return hasBeenSeen.value;
}

const _minSeenTime = Duration(milliseconds: 400);

extension on ScrollPosition {
  bool isInView(RenderBox box) {
    final viewport = RenderAbstractViewport.of(box);
    final offsetAtTop = viewport.getOffsetToReveal(box, 0).offset;
    final offsetAtBottom = viewport.getOffsetToReveal(box, 1).offset;
    // Between these two offsets, a box shorter than the view is all in view,
    // and a taller box fills the view. Allow a tenth of the box more on each
    // side. Without this, a box about as tall as the view is in view only at
    // one exact offset.
    final tolerance = 0.1 * box.size.height;
    return pixels >= math.min(offsetAtTop, offsetAtBottom) - tolerance &&
        pixels <= math.max(offsetAtTop, offsetAtBottom) + tolerance;
  }
}
