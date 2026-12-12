import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

/// Turns mouse wheel notches into smooth motion of the scroll view that
/// holds [child]. A trackpad, touch and the keyboard move the view
/// directly. With reduced motion, a notch moves it directly too. In a
/// browser that reports a trackpad as a mouse, the first event of a trackpad's
/// series moves the view as a notch does.
///
/// Put it inside a scroll view that scrolls down. The inner widget gets a
/// wheel event first, and the first widget to claim the event handles it.
class SmoothWheelScroll extends HookWidget {
  const SmoothWheelScroll({
    super.key,
    required this.isTrackpadReportedAsMouse,
    required this.child,
  });

  /// Whether the browser reports a trackpad's scroll events as a mouse's,
  /// as Firefox does.
  final bool isTrackpadReportedAsMouse;

  final Widget child;

  /// How long the view moves after a notch.
  static const notchDuration = Duration(milliseconds: 300);

  @override
  Widget build(BuildContext context) {
    final position = Scrollable.of(context).position;
    assert(
      position.axisDirection == AxisDirection.down,
      'SmoothWheelScroll moves only a scroll view that scrolls down.',
    );
    final isMotionReduced = MediaQuery.disableAnimationsOf(context);
    final lastMotion = useRef<_NotchMotion?>(null);
    final previousMouseEventTime = useRef<Duration?>(null);

    _NotchMotion? runningMotion() =>
        lastMotion.value?.isRunning ?? false ? lastMotion.value : null;

    return Listener(
      // Get the events over empty space in [child] too. Without this, the
      // scroll view jumps for them instead of easing.
      behavior: HitTestBehavior.translucent,
      onPointerSignal: (event) {
        if (isMotionReduced) return;
        if (event is! PointerScrollEvent) return;
        if (event.kind != PointerDeviceKind.mouse) return;
        // A NestedScrollView moves two positions together, and this supports
        // only one.
        if (position is! ScrollPositionWithSingleContext) return;

        // Count a mouse event soon after the previous one as a trackpad's,
        // if the browser reports a trackpad as a mouse.
        final previousEventTime = previousMouseEventTime.value;
        previousMouseEventTime.value = event.timeStamp;
        final isFromTrackpad =
            isTrackpadReportedAsMouse &&
            previousEventTime != null &&
            event.timeStamp - previousEventTime <= _maxTrackpadEventInterval;

        final from = runningMotion()?.target ?? position.pixels;
        final target = (from + event.scrollDelta.dy).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        );
        // Pass the event to the outer scroll view if scrolled to the end of
        // this one.
        if (target == position.pixels) return;
        GestureBinding.instance.pointerSignalResolver.register(event, (_) {
          if (isFromTrackpad) {
            position.jumpTo(target);
            return;
          }
          position.beginActivity(
            lastMotion.value = _NotchMotion(
              position,
              from: position.pixels,
              target: target,
              // Quick notches keep their speed, so they do not stutter.
              velocity: runningMotion()?.velocity ?? 0,
              vsync: position.context.vsync,
            ),
          );
        });
      },
      child: child,
    );
  }
}

const _maxTrackpadEventInterval = Duration(milliseconds: 40);

/// Moves a scroll view to [target] on a spring.
class _NotchMotion extends BallisticScrollActivity {
  _NotchMotion(
    ScrollActivityDelegate delegate, {
    required double from,
    required this.target,
    required double velocity,
    required TickerProvider vsync,
  }) : super(
         delegate,
         SpringSimulation(_spring, from, target, velocity, snapToEnd: true),
         vsync,
         // Otherwise the scroll view takes the next notch and jumps.
         false,
       );

  static final _spring = SpringDescription.withDurationAndBounce(
    duration: SmoothWheelScroll.notchDuration,
  );

  final double target;

  bool isRunning = true;

  // A ballistic activity turns into a fling here, which ends away from
  // [target]. Keep the spring, as animateTo does.
  @override
  void applyNewDimensions() {}

  @override
  void dispose() {
    isRunning = false;
    super.dispose();
  }
}
