import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/scroll/landing_drag_shot_decorator.dart';
import '../../viewport/motion.dart';
import '../ref_value_listenable.dart';

final landingDragShotDecoratorProvider = Provider<LandingDragShotDecorator>((
  ref,
) {
  final drag = LandingDragShotDecorator(
    isMotionReduced: ref.valueListenable(isMotionReducedProvider),
  );
  ref.onDispose(drag.dispose);
  return drag;
});
