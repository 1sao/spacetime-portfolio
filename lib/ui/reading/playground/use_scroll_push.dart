import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import '../../shows_box.dart';
import 'key_render_box.dart';
import 'scroll_push.dart';

/// Calls [onPush] on each frame of a scroll, with the speed from
/// [ScrollPush.next], while any part of the widget with [key] is in view.
void useScrollPush(
  GlobalKey key, {
  required bool isEnabled,
  required ValueChanged<double> onPush,
}) {
  final position = Scrollable.of(useContext()).position;
  useEffect(() {
    if (!isEnabled) return null;
    var scrollPush = ScrollPush(startOffset: position.pixels);
    var lastTick = Duration.zero;
    late final Ticker ticker;
    ticker = Ticker((sinceStart) {
      final sinceLastTick = sinceStart - lastTick;
      lastTick = sinceStart;
      // Follow the scroll also while the widget is out of view. Without this,
      // the widget gets a push when it comes into view in a steady scroll.
      final push = scrollPush.next(
        scrollOffset: position.pixels,
        seconds: sinceLastTick.inMicroseconds / Duration.microsecondsPerSecond,
      );
      final box = key.renderBox;
      if (box != null && position.shows(box)) onPush(push);
      if (scrollPush.isOver) ticker.stop();
    });
    void startToFollow() {
      if (ticker.isActive) return;
      scrollPush = ScrollPush(startOffset: position.pixels);
      lastTick = Duration.zero;
      ticker.start();
    }

    position.addListener(startToFollow);
    return () {
      position.removeListener(startToFollow);
      ticker.dispose();
    };
  }, [position, isEnabled]);
}
