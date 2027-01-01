import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/combined_value.dart';
import '../viewport/lifecycle_resumed.dart';
import 'is_visitor_reading.dart';
import 'ref_value_listenable.dart';

/// How many steps the stars' twinkle animation has advanced. A star takes
/// many steps for one twinkle, and each star starts at a different step.
final twinkleStepProvider = Provider.autoDispose<ValueListenable<int>>((ref) {
  // TODO: Stop the twinkle and the disk's spin while another page, such as the
  //  license page, covers SitePage. The scene is not drawn then, but the timer
  //  and the scene clock still run.
  final twinkleStep = ValueNotifier(0);
  final stepDuration = combine2(
    ref.valueListenable(isLifecycleResumedProvider),
    ref.watch(isVisitorReadingProvider),
    (isResumed, isVisitorReading) => switch ((isResumed, isVisitorReading)) {
      (false, _) => null,
      (true, false) => _stepsPerSecond.asStepDuration,
      (true, true) => _stepsPerSecondWhileReading.asStepDuration,
    },
  );

  Timer? timer;
  void restartTimer() {
    timer?.cancel();
    timer = switch (stepDuration.value) {
      final duration? => Timer.periodic(duration, (_) => twinkleStep.value++),
      null => null,
    };
  }

  stepDuration.addListener(restartTimer);
  restartTimer();

  ref.onDispose(() {
    timer?.cancel();
    stepDuration.dispose();
    twinkleStep.dispose();
  });
  return twinkleStep;
});

const _stepsPerSecond = 6.0;
const _stepsPerSecondWhileReading = 1.5;

extension on double {
  Duration get asStepDuration =>
      Duration(microseconds: Duration.microsecondsPerSecond ~/ this);
}
