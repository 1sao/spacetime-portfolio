import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/camera/camera.dart';
import '../../space/combined_value.dart';
import '../../space/scroll/arrival.dart';
import '../../space/scroll/arrival_shot_decorator.dart';
import '../../space/scroll/default_station_transition.dart';
import '../../space/scroll/dolly_zoom_arrival.dart';
import '../../space/scroll/follow_cursor_shot_decorator.dart';
import '../../space/scroll/highlight_spin_shot_decorator.dart';
import '../../space/scroll/line_up_arrival.dart';
import '../../space/scroll/shot_decorator.dart';
import '../../space/scroll/station_change_shot_decorator.dart';
import '../../space/scroll/swing_in_arrival.dart';
import '../../space/scroll/tilt_down_arrival.dart';
import '../../space/scroll/wobble_shot_decorator.dart';
import '../../viewport/motion.dart';
import '../framing/scene_screen.dart';
import '../is_reading.dart';
import '../loading_notice_gone.dart';
import '../page_scroll.dart';
import '../ref_value_listenable.dart';
import '../render/loading/scene_detail.dart';
import '../render/loading/scene_shown.dart';
import 'arrival_style.dart';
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
    transitionFor: defaultStationTransition,
  );
  final drag = ref.watch(landingDragShotDecoratorProvider);
  final wobble = WobbleShotDecorator(
    fractionOf: wobbleFractionOf,
    isMotionReduced: isMotionReduced,
    isHeld: ref.watch(isReadingProvider),
  );
  final followCursor = FollowCursorShotDecorator(
    cursorPosition: cursor,
    fractionOf: followCursorFractionOf,
    isMotionReduced: isMotionReduced,
  );
  // Move the camera when the loading notice has left, so that its exit and
  // the move do not mix.
  final isCameraArrivalReady = combine2(
    isSceneShown,
    ref.valueListenable(isLoadingNoticeGoneProvider),
    (isSceneShown, isNoticeGone) => isSceneShown && isNoticeGone,
  );
  final cameraArrival = ArrivalShotDecorator(
    ref
        .watch(arrivalStyleProvider)
        .arrivalFor(ref.valueListenable(sceneScreenProvider)),
    isSceneShown: isCameraArrivalReady,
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
    cameraArrival.dispose();
    isCameraArrivalReady.dispose();
    highlightSpin.dispose();
  });
  return List.unmodifiable([
    lineUp,
    stationChange,
    drag,
    wobble,
    followCursor,
    cameraArrival,
    highlightSpin,
  ]);
});

extension on ArrivalStyle {
  Arrival arrivalFor(ValueListenable<Screen> screen) => switch (this) {
    .swingIn => const SwingInArrival(),
    .dollyZoom => const DollyZoomArrival(),
    .reverseDollyZoom => const DollyZoomArrival.reverse(),
    .tiltDown => TiltDownArrival(screen),
  };
}
