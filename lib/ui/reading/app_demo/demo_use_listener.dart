import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../telemetry/analytics.dart';
import '../../../telemetry/analytics_event.dart';

/// Reports to analytics the first time that the visitor taps [child], an app
/// demo's screen, and the first time that they scroll a list in it.
class DemoUseListener extends HookConsumerWidget {
  const DemoUseListener({super.key, required this.demoId, required this.child});

  final String demoId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Report each action once while this demo is built: a wheel scrolls in
    // many steps, and each event counts toward Umami's limit.
    final reportedActions = useMemoized(() => <DemoAction>{});
    void reportUse(DemoAction action) {
      if (reportedActions.add(action)) {
        ref.read(analyticsProvider).report(DemoUsed(demoId, action));
      }
    }

    final pointerDownPosition = useRef<Offset?>(null);
    return Listener(
      onPointerDown: (event) => pointerDownPosition.value = event.position,
      // Count a tap, not a swipe that starts on [child]: such a swipe may
      // scroll the page.
      onPointerUp: (event) {
        final downPosition = pointerDownPosition.value;
        if (downPosition != null &&
            (event.position - downPosition).distance < kTouchSlop) {
          reportUse(.tap);
        }
      },
      child: NotificationListener<UserScrollNotification>(
        onNotification: (notification) {
          // Leave out a swipe at a list's end, because it does not move the
          // demo.
          if (notification.hasRoomToScroll) reportUse(.scroll);
          return false;
        },
        child: child,
      ),
    );
  }
}

extension on UserScrollNotification {
  /// Whether the list can move in the direction of the visitor's scroll.
  bool get hasRoomToScroll => switch (direction) {
    .idle => false,
    .reverse => metrics.extentAfter > 0,
    .forward => metrics.extentBefore > 0,
  };
}
