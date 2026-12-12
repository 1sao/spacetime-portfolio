import 'package:flutter/gestures.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'has_visitor_used_demo.dart';

/// Notes in [hasVisitorUsedDemoProvider] when the visitor taps [child], an
/// app demo's screen, or scrolls a list in it.
class DemoUseListener extends HookConsumerWidget {
  const DemoUseListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void noteUse() => ref.read(hasVisitorUsedDemoProvider.notifier).noteUse();
    final pointerDownPosition = useRef<Offset?>(null);
    return Listener(
      onPointerDown: (event) => pointerDownPosition.value = event.position,
      // Count a tap, not a swipe that starts on [child]: such a swipe may
      // scroll the page.
      onPointerUp: (event) {
        final downPosition = pointerDownPosition.value;
        if (downPosition != null &&
            (event.position - downPosition).distance < kTouchSlop) {
          noteUse();
        }
      },
      child: NotificationListener<UserScrollNotification>(
        onNotification: (notification) {
          // Leave out a swipe at a list's end, because it does not move the
          // demo.
          if (notification.hasRoomToScroll) noteUse();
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

/// Asks the visitor to use the app demos, until they use one.
class DemoHint extends ConsumerWidget {
  const DemoHint({super.key, required this.style});

  final TextStyle style;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AnimatedOpacity(
    opacity: ref.watch(hasVisitorUsedDemoProvider) ? 0 : 1,
    duration: Durations.medium2,
    // Keep the hint from screen readers: they cannot use the demo.
    child: ExcludeSemantics(
      child: Text(
        'Try interacting with the demo.',
        textAlign: .center,
        style: style,
      ),
    ),
  );
}
