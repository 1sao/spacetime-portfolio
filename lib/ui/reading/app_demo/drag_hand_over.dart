import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

/// Scrolls the page with the rest of a drag that reaches either end of the
/// main list in [child], an app demo's screen. A fling goes on to the page
/// only if the list was at that end before the drag.
class DragHandOver extends HookWidget {
  const DragHandOver({
    super.key,
    required this.deviceScale,
    required this.child,
  });

  /// The size of the demo's pixels on the page: 1 is full size.
  final double deviceScale;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final page = Scrollable.maybeOf(context)?.position;
    final offsetBeforeDrag = useRef<double?>(null);
    return NotificationListener<OverscrollIndicatorNotification>(
      onNotification: (notification) {
        // Show no stretch at the main list's ends, after a fling too. Without
        // this, the list stretches while a drag moves the page.
        if (notification.isFromMainList) notification.disallowIndicator();
        return false;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          final list = notification.metrics;
          if (!notification.isFromMainList || list.axis != .vertical) {
            return false;
          }
          switch (notification) {
            case ScrollStartNotification():
              offsetBeforeDrag.value = list.pixels;
            case OverscrollNotification(dragDetails: _?, :final overscroll):
              page?.pointerScroll(overscroll * deviceScale);
            // Fling the page only if the list was at this end before the
            // drag. This needs no check for the end, because elsewhere a fling
            // moves the list itself, and that scroll ends without dragDetails.
            case ScrollEndNotification(:final dragDetails?)
                when list.pixels == offsetBeforeDrag.value:
              page?.fling(dragDetails.primaryVelocity! * deviceScale);
          }
          return false;
        },
        child: child,
      ),
    );
  }
}

extension on ViewportNotificationMixin {
  /// Whether the demo's main list sent this, not a scroll view inside that
  /// list.
  bool get isFromMainList => depth == 0;
}

extension on ScrollPosition {
  /// Flings as a drag that ends at [fingerVelocity] does. With goBallistic
  /// alone, the next flick over the device would go to the demo, not to the
  /// moving page.
  void fling(double fingerVelocity) => drag(DragStartDetails(), () {}).end(
    DragEndDetails(
      velocity: Velocity(pixelsPerSecond: Offset(0, fingerVelocity)),
      primaryVelocity: fingerVelocity,
    ),
  );
}
