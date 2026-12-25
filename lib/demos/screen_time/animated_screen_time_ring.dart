import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import 'screen_time_content.dart';
import 'screen_time_ring.dart';

/// A [ScreenTimeRing] that shows no used time until [hasAnimationStarted] is
/// true, then fills with the time that the [apps] used. It also animates each
/// change of [limitInMinutes]. With reduced motion, it shows the end state at
/// once.
class AnimatedScreenTimeRing extends HookWidget {
  const AnimatedScreenTimeRing({
    super.key,
    required this.apps,
    required this.limitInMinutes,
    required this.hasAnimationStarted,
  });

  final List<UsedApp> apps;
  final int limitInMinutes;
  final bool hasAnimationStarted;

  static const _fillTime = Duration(milliseconds: 1500);
  static const _limitChangeTime = Durations.long4;

  @override
  Widget build(BuildContext context) {
    final isMotionReduced = MediaQuery.disableAnimationsOf(context);
    return ScreenTimeRing(
      apps: apps,
      limitInMinutes: _useAnimated(
        limitInMinutes.toDouble(),
        duration: isMotionReduced ? .zero : _limitChangeTime,
      ),
      fill: _useAnimated(
        hasAnimationStarted || isMotionReduced ? 1 : 0,
        duration: isMotionReduced ? .zero : _fillTime,
      ),
    );
  }
}

/// Returns [target]. When it changes, goes to the new value in [duration].
double _useAnimated(double target, {required Duration duration}) {
  final controller = useAnimationController(
    initialValue: target,
    lowerBound: .negativeInfinity,
    upperBound: .infinity,
  );
  useEffect(() {
    controller.animateTo(
      target,
      duration: duration,
      curve: Curves.easeOutQuart,
    );
    return null;
  }, [target]);
  return useAnimation(controller);
}
