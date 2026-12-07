import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../space/combined_value.dart';
import '../space/scroll/arrival_shot_decorator.dart';
import '../space/scroll/default_station_transition.dart';
import '../space/scroll/follow_cursor_shot_decorator.dart';
import '../space/scroll/highlight_spin_shot_decorator.dart';
import '../space/scroll/line_up_arrival.dart';
import '../space/scroll/shot_decorator.dart';
import '../space/scroll/station_change_shot_decorator.dart';
import '../space/scroll/tilt_down_arrival.dart';
import '../space/scroll/wobble_shot_decorator.dart';
import '../viewport/motion.dart';
import 'cursor_position.dart';
import 'framing/scene_screen.dart';
import 'highlighted_body.dart';
import 'landing_drag_shot_decorator_provider.dart';
import 'page_scroll.dart';
import 'ref_value_listenable.dart';
import 'render/scene_ready.dart';

final shotDecoratorsProvider = Provider.autoDispose<List<ShotDecorator>>((ref) {
  final scroll = ref.watch(pageScrollControllerProvider);
  final cursor = ref.watch(cursorPositionProvider);
  final isMotionReduced = ref.valueListenable(isMotionReducedProvider);
  final isSceneReady = ref.valueListenable(isSceneReadyProvider);

  final lineUp = ArrivalShotDecorator(
    const LineUpArrival(),
    isSceneReady: isSceneReady,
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
    transitionFor: defaultStationTransition,
  );
  final drag = ref.watch(landingDragShotDecoratorProvider);
  final wobble = WobbleShotDecorator(
    fractionOf: wobbleFractionOf,
    isMotionReduced: isMotionReduced,
  );
  final followCursor = FollowCursorShotDecorator(
    cursorPosition: cursor,
    fractionOf: followCursorFractionOf,
    isMotionReduced: isMotionReduced,
  );
  final tiltDown = ArrivalShotDecorator(
    TiltDownArrival(ref.valueListenable(sceneScreenProvider)),
    isSceneReady: isSceneReady,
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
