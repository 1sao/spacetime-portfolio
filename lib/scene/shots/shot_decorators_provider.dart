import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/combined_value.dart';
import '../../space/scroll/arrival_shot_decorator.dart';
import '../../space/scroll/default_station_transition.dart';
import '../../space/scroll/follow_cursor_shot_decorator.dart';
import '../../space/scroll/highlight_spin_shot_decorator.dart';
import '../../space/scroll/line_up_arrival.dart';
import '../../space/scroll/shot_decorator.dart';
import '../../space/scroll/station_change_shot_decorator.dart';
import '../../space/scroll/tilt_down_arrival.dart';
import '../../space/scroll/wobble_shot_decorator.dart';
import '../../viewport/motion.dart';
import '../framing/scene_screen.dart';
import '../page_scroll.dart';
import '../pixel_art/dissolve.dart';
import '../pixel_art/reading_stillness.dart';
import '../ref_value_listenable.dart';
import '../render/loading/scene_detail.dart';
import '../render/loading/scene_shown.dart';
import 'cursor_position.dart';
import 'highlighted_body.dart';
import 'landing_drag_shot_decorator_provider.dart';

final shotDecoratorsProvider = Provider.autoDispose<List<ShotDecorator>>((ref) {
  final scroll = ref.watch(pageScrollControllerProvider);
  final cursor = ref.watch(cursorPositionProvider);
  final isMotionReduced = ref.valueListenable(isMotionReducedProvider);
  // The bodies line up in the arrival, so it waits for them.
  final isSceneShown = ref.valueListenable(
    isSceneShownProvider(SceneDetail.full),
  );

  final lineUp = ArrivalShotDecorator(
    const LineUpArrival(),
    isSceneShown: isSceneShown,
    isMotionReduced: isMotionReduced,
  );
  final stationChangeInputs = combine3(
    scroll.pageOffset,
    scroll.pendingDestination,
    isMotionReduced,
    (pageOffset, pageDestination, isMotionReduced) => (
      pageOffset: pageOffset,
      pageDestination: pageDestination,
      isMotionReduced: isMotionReduced,
    ),
  );
  final stationChange = StationChangeShotDecorator(
    stationChangeInputs,
    transitionFor: (change) => defaultStationTransition(
      change,
      // Read at each change, because a new decorator would start its
      // animation again.
      softening: ref.read(hasDissolveProvider) ? .none : .soft,
    ),
  );
  final drag = ref.watch(landingDragShotDecoratorProvider);
  final wobble = WobbleShotDecorator(
    fractionOf: wobbleFractionOf,
    isMotionReduced: isMotionReduced,
    isHeld: ref.watch(readingStillnessProvider).isHeld,
  );
  final followCursor = FollowCursorShotDecorator(
    cursorPosition: cursor,
    fractionOf: followCursorFractionOf,
    isMotionReduced: isMotionReduced,
  );
  final tiltDown = ArrivalShotDecorator(
    TiltDownArrival(ref.valueListenable(sceneScreenProvider)),
    isSceneShown: isSceneShown,
    isMotionReduced: isMotionReduced,
  );
  final highlightSpin = HighlightSpinShotDecorator(
    highlightedBody: ref.watch(highlightedBodyProvider),
    isMotionReduced: isMotionReduced,
  );
  ref.onDispose(() {
    lineUp.dispose();
    stationChange.dispose();
    stationChangeInputs.dispose();
    wobble.dispose();
    followCursor.dispose();
    tiltDown.dispose();
    highlightSpin.dispose();
  });
  return List.unmodifiable([
    lineUp,
    stationChange,
    drag,
    wobble,
    followCursor,
    tiltDown,
    highlightSpin,
  ]);
});
