import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/scroll/arrival_shot_decorator.dart';
import '../../space/scroll/default_station_transition.dart';
import '../../space/scroll/follow_cursor_shot_decorator.dart';
import '../../space/scroll/highlight_spin_shot_decorator.dart';
import '../../space/scroll/line_up_arrival.dart';
import '../../space/scroll/shot_decorator.dart';
import '../../space/scroll/spin_drift_shot_decorator.dart';
import '../../space/scroll/station_change_shot_decorator.dart';
import '../../space/scroll/tilt_down_arrival.dart';
import '../../space/scroll/wobble_shot_decorator.dart';
import '../../utils/combined_value.dart';
import '../../viewport/lifecycle_resumed.dart';
import '../../viewport/motion.dart';
import '../framing/distance_off_screen.dart';
import '../framing/scene_screen.dart';
import '../framing/scroll_script_provider.dart';
import '../is_visitor_reading.dart';
import '../page_scroll.dart';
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

  final isNotResumed = ref
      .valueListenable(isLifecycleResumedProvider)
      .map((isResumed) => !isResumed);
  final isIdleMotionHeld = combine2(
    isNotResumed,
    ref.watch(isVisitorReadingProvider),
    (isNotResumed, isVisitorReading) => isNotResumed || isVisitorReading,
  );

  final isLandingShown = combine2(
    scroll.pageOffset,
    ref.valueListenable(scrollScriptProvider),
    (pageOffset, script) => script.isLandingAt(pageOffset),
  );
  // Hold the hole's spin until the bodies show. Without this, its frames can
  // wait for the bodies' shaders to compile on Windows, and the loading notice
  // stays a second longer.
  final isHoleSpinHeld = combine3(
    isIdleMotionHeld,
    isMotionReduced,
    isSceneShown,
    (isIdleMotionHeld, isMotionReduced, isSceneShown) =>
        isIdleMotionHeld || isMotionReduced || !isSceneShown,
  );
  final isBodySpinHeld = combine2(
    isHoleSpinHeld,
    isLandingShown,
    (isHoleSpinHeld, isLandingShown) => isHoleSpinHeld || isLandingShown,
  );
  final spinDrift = SpinDriftShotDecorator(
    areBodiesHeld: isBodySpinHeld,
    isHoleHeld: isHoleSpinHeld,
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
    transitionFor: defaultStationTransition,
  );

  final drag = ref.watch(landingDragShotDecoratorProvider);

  // Wobble only in the WebAssembly build. The JavaScript build cannot move the
  // scene by less than a device pixel, so there a slow wobble shows as jumps.
  final wobble = kIsWasm
      ? WobbleShotDecorator(
          fractionOf: wobbleFractionOf,
          isMotionReduced: isMotionReduced,
          isHeld: isIdleMotionHeld,
        )
      : null;

  final followCursor = FollowCursorShotDecorator(
    cursorPosition: cursor,
    fractionOf: followCursorFractionOf,
    isMotionReduced: isMotionReduced,
    isHeld: isNotResumed,
  );

  final tiltDown = ArrivalShotDecorator(
    TiltDownArrival(
      move: ref.valueListenable(
        sceneScreenProvider.select((screen) => screen.landingDistanceOffScreen),
      ),
    ),
    isSceneShown: isSceneShown,
    isMotionReduced: isMotionReduced,
  );

  final highlightSpin = HighlightSpinShotDecorator(
    highlightedBody: ref.watch(highlightedBodyProvider),
    isMotionReduced: isMotionReduced,
  );

  ref.onDispose(() {
    spinDrift.dispose();
    isBodySpinHeld.dispose();
    isHoleSpinHeld.dispose();
    isLandingShown.dispose();
    lineUp.dispose();
    stationChange.dispose();
    stationChangeInputs.dispose();
    wobble?.dispose();
    followCursor.dispose();
    tiltDown.dispose();
    highlightSpin.dispose();
    isIdleMotionHeld.dispose();
    isNotResumed.dispose();
  });

  return List.unmodifiable([
    spinDrift,
    lineUp,
    stationChange,
    drag,
    ?wobble,
    followCursor,
    tiltDown,
    highlightSpin,
  ]);
});
