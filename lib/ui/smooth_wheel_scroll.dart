import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

/// Turns mouse wheel notches into smooth motion of the scroll view that
/// holds [child]. A trackpad, touch and the keyboard move the view
/// directly. With reduced motion, a notch moves it directly too.
///
/// Put it inside a scroll view that scrolls down. The inner widget gets a
/// wheel event first, and the first widget to claim the event handles it.
class SmoothWheelScroll extends HookWidget {
  const SmoothWheelScroll({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final position = Scrollable.of(context).position;
    assert(
      position.axisDirection == AxisDirection.down,
      'SmoothWheelScroll moves only a scroll view that scrolls down.',
    );
    final isMotionReduced = MediaQuery.disableAnimationsOf(context);
    final lastMotion = useRef<_NotchMotion?>(null);

    _NotchMotion? runningMotion() =>
        lastMotion.value?.isRunning ?? false ? lastMotion.value : null;

    return Listener(
      // The scroll view gets notches over empty space in [child], so this
      // must get them too.
      behavior: HitTestBehavior.translucent,
      onPointerSignal: (event) {
        if (isMotionReduced) return;
        if (event is! PointerScrollEvent) return;
        if (event.kind != PointerDeviceKind.mouse) return;
        // A NestedScrollView moves two positions together, and this moves
        // only one.
        if (position is! ScrollPositionWithSingleContext) return;
        final from = runningMotion()?.target ?? position.pixels;
        final target = (from + event.scrollDelta.dy).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        );
        // At its end, the view leaves the notch to the scroll view around it.
        if (target == position.pixels) return;
        GestureBinding.instance.pointerSignalResolver.register(event, (_) {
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
         SpringSimulation(
           _spring,
           from,
           target,
           velocity,
           snapToEnd: true,
         ),
         vsync,
         // Otherwise the scroll view takes the next notch and jumps.
         false,
       );

  static final _spring = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 300),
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
