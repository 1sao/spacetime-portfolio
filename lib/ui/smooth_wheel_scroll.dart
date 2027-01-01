import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

/// Turns mouse wheel notches into smooth motion of the scroll view that
/// holds [child]. A trackpad, touch and the keyboard move the view
/// directly. With reduced motion, a notch moves it directly too. With
/// [countsQuickEventsAsTrackpad], the first event of a trackpad's scroll also
/// moves it smoothly, because only the quick events after it show that it is a
/// trackpad.
///
/// Put it inside a scroll view that scrolls down. The inner widget gets a
/// wheel event first, and the first widget to claim the event handles it.
class SmoothWheelScroll extends HookWidget {
  const SmoothWheelScroll({
    super.key,
    required this.countsQuickEventsAsTrackpad,
    required this.isCurrentEventFromTrackpad,
    required this.child,
  });

  /// Whether to count quick mouse events as a trackpad's. Firefox needs this,
  /// because nothing else in its events tells the two apart.
  final bool countsQuickEventsAsTrackpad;

  /// Whether the mouse event that Flutter handles now is really from a
  /// trackpad. False if the browser gives no sign of it.
  final bool Function() isCurrentEventFromTrackpad;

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

        final previousEventTime = previousMouseEventTime.value;
        previousMouseEventTime.value = event.timeStamp;
        final isKnownTrackpadEvent = isCurrentEventFromTrackpad();
        final isFromTrackpad =
            isKnownTrackpadEvent ||
            countsQuickEventsAsTrackpad &&
                previousEventTime != null &&
                event.timeStamp - previousEventTime <=
                    _maxTrackpadEventInterval;

        final motion = runningMotion();
        // Drop the rest of a mouse notch when a trackpad takes over. Without
        // this, the page leaps to the notch's end.
        final from = isKnownTrackpadEvent
            ? position.pixels
            : motion?.target ?? position.pixels;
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
          if (motion != null) {
            motion.retarget(target, from: position.pixels);
            return;
          }
          position.beginActivity(
            lastMotion.value = _NotchMotion(
              position,
              _NotchSpring(from: position.pixels, target: target),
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
    ScrollActivityDelegate delegate,
    this._spring, {
    required TickerProvider vsync,
  }) : super(
         delegate,
         _spring,
         vsync,
         // Otherwise the scroll view takes the next notch and jumps.
         false,
       );

  final _NotchSpring _spring;

  double get target => _spring.target;

  bool isRunning = true;

  void retarget(double target, {required double from}) =>
      _spring.retarget(target, from: from);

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

/// A spring whose target can change while it moves.
///
/// With it, quick notches share one [_NotchMotion]. A scroll activity does not
/// move the page in its first frame, so if each notch started its own, the page
/// would stand still while a notch comes in every frame.
class _NotchSpring extends Simulation {
  _NotchSpring({required double from, required this.target})
    : _spring = _springBetween(from, target, velocity: 0);

  static final _description = SpringDescription.withDurationAndBounce(
    duration: SmoothWheelScroll.notchDuration,
  );

  static SpringSimulation _springBetween(
    double from,
    double target, {
    required double velocity,
  }) => SpringSimulation(_description, from, target, velocity, snapToEnd: true);

  double target;
  SpringSimulation _spring;
  double _springStartTime = 0;
  double _lastFrameTime = 0;

  /// Keeps the speed, so that quick notches do not stutter.
  void retarget(double target, {required double from}) {
    _spring = _springBetween(from, target, velocity: dx(_lastFrameTime));
    _springStartTime = _lastFrameTime;
    this.target = target;
  }

  @override
  double x(double time) {
    _lastFrameTime = time;
    return _spring.x(time - _springStartTime);
  }

  @override
  double dx(double time) => _spring.dx(time - _springStartTime);

  @override
  bool isDone(double time) => _spring.isDone(time - _springStartTime);
}
