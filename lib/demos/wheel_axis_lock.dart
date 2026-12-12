import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

/// Scrolls along one axis at a time for wheel events over [child]. Without
/// this, a row in a list takes the sideways part of a slightly diagonal
/// trackpad gesture, and the list stands still:
/// https://github.com/flutter/flutter/issues/143276.
///
/// Put it inside a scroll view that scrolls sideways. There it gets a wheel
/// event before the scroll view does, and the first widget to claim the event
/// handles it.
class WheelAxisLock extends HookWidget {
  const WheelAxisLock({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mainAxis = useMemoized(_MainWheelAxis.new);
    return Listener(
      // Get the events over the gaps in [child] too.
      behavior: .opaque,
      onPointerSignal: (event) {
        if (event is! PointerScrollEvent) return;
        // Leave a mouse wheel with Shift to Flutter, which turns its vertical
        // distance into a sideways scroll.
        if (event.kind == .mouse && HardwareKeyboard.instance.isShiftPressed) {
          return;
        }
        final axis = mainAxis.addAndGetAxis(event);
        final Offset(:dx, :dy) = event.scrollDelta;
        // Leave a purely vertical event to the scroll views around the row,
        // because they can ease a mouse notch. The pointerScroll below always
        // jumps.
        if (axis == .vertical && dx == 0) return;
        GestureBinding.instance.pointerSignalResolver.register(event, (_) {
          switch (axis) {
            case .horizontal:
              Scrollable.of(context).position.pointerScroll(dx);
            case .vertical:
              context.verticalPositionWithRoomFor(dy)?.pointerScroll(dy);
          }
        });
      },
      child: child,
    );
  }
}

/// Finds the main axis of the latest wheel events. Old events count less and
/// less, so the axis follows a turn after a few events, but not the wobble of a
/// finger. Chromium does much the same for trackpad scrolls on macOS.
class _MainWheelAxis {
  /// How much the earlier events still count after each new event.
  static const _decay = 0.8;

  /// The longest time between two events of one gesture. After a longer pause,
  /// the earlier events do not count.
  static const _maxEventInterval = Duration(milliseconds: 100);

  Duration? _lastEventTime;
  var _recentDistanceX = 0.0;
  var _recentDistanceY = 0.0;

  Axis addAndGetAxis(PointerScrollEvent event) {
    final lastEventTime = _lastEventTime;
    final isNewGesture =
        lastEventTime == null ||
        event.timeStamp - lastEventTime > _maxEventInterval;
    _lastEventTime = event.timeStamp;

    final decay = isNewGesture ? 0 : _decay;
    _recentDistanceX = _recentDistanceX * decay + event.scrollDelta.dx.abs();
    _recentDistanceY = _recentDistanceY * decay + event.scrollDelta.dy.abs();
    return _recentDistanceX > _recentDistanceY ? .horizontal : .vertical;
  }
}

extension on BuildContext {
  /// The position of the nearest vertical scroll view that is not at its end
  /// in the direction of [delta], or null.
  ScrollPosition? verticalPositionWithRoomFor(double delta) {
    var scrollable = Scrollable.maybeOf(this, axis: .vertical);
    while (scrollable != null && !scrollable.position.hasRoomFor(delta)) {
      scrollable = Scrollable.maybeOf(scrollable.context, axis: .vertical);
    }
    return scrollable?.position;
  }
}

extension on ScrollPosition {
  bool hasRoomFor(double delta) =>
      delta > 0 ? extentAfter > 0 : extentBefore > 0;
}
