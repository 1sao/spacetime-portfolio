import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../space/combined_value.dart';
import '../space/scroll/follow_cursor_shot_decorator.dart';
import '../space/scroll/glide_shot_decorator.dart';
import '../space/scroll/shot_decorator.dart';
import '../space/scroll/wobble_shot_decorator.dart';
import '../viewport/motion.dart';
import 'cursor_position.dart';
import 'landing_drag_shot_decorator_provider.dart';
import 'page_scroll.dart';
import 'ref_value_listenable.dart';

final shotDecoratorsProvider = Provider.autoDispose<List<ShotDecorator>>((ref) {
  final scroll = ref.watch(pageScrollControllerProvider);
  final cursor = ref.watch(cursorPositionProvider);
  final isMotionReduced = ref.valueListenable(isMotionReducedProvider);

  final glideInputs = combine3(
    scroll.pageOffset,
    scroll.pendingDestination,
    isMotionReduced,
    (pageOffset, pageDestination, isMotionReduced) => (
      pageOffset: pageOffset,
      pageDestination: pageDestination,
      isMotionReduced: isMotionReduced,
    ),
  );
  final glide = GlideShotDecorator(glideInputs);
  final wobble = WobbleShotDecorator(
    fractionOf: wobbleFractionOf,
    isMotionReduced: isMotionReduced,
  );
  final followCursor = FollowCursorShotDecorator(
    cursorPosition: cursor,
    fractionOf: followCursorFractionOf,
    isMotionReduced: isMotionReduced,
  );
  ref.onDispose(() {
    glide.dispose();
    wobble.dispose();
    followCursor.dispose();
    glideInputs.dispose();
  });
  return List.unmodifiable([
    glide,
    ref.watch(landingDragShotDecoratorProvider),
    wobble,
    followCursor,
  ]);
});
