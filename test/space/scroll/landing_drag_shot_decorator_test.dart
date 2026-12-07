import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/scroll/landing_drag_shot_decorator.dart';
import 'package:spacetime_portfolio/space/scroll/scroll_script.dart';
import 'package:spacetime_portfolio/space/station/framing.dart';
import 'package:spacetime_portfolio/space/station/screen_point.dart';
import 'package:spacetime_portfolio/space/station/station.dart';
import 'package:vector_math/vector_math_64.dart';

import '../../frames.dart';
import '../../matchers.dart';
import 'scripts.dart';

void main() {
  final script = wideWindowScript();

  test('a drag on the Landing runs the clocks on and turns the camera, and '
      'after it ends, both run back', () {
    final run = _DragRun(script);
    final still = run.frame(0);

    run.drag.startDrag();
    for (var step = 0; step < 30; step++) {
      run.drag.dragBy(10, 4);
      run.frame(frameSeconds);
    }
    final dragged = run.frame(frameSeconds);

    expect(dragged.clocks.orbitTime, greaterThan(still.clocks.orbitTime));
    expect(dragged.clocks.holeSpinTime, greaterThan(still.clocks.holeSpinTime));
    expect(
      dragged.camera.fromTarget.azimuth,
      isNot(nearlyEquals(still.camera.fromTarget.azimuth)),
    );
    expect(run.drag.isTickNeeded.value, isTrue);

    run.drag.endDrag();
    for (var seconds = 0.0; seconds < 1.3; seconds += frameSeconds) {
      run.frame(frameSeconds);
    }
    final rewound = run.frame(frameSeconds);

    expect(run.drag.isTickNeeded.value, isFalse);
    expect(rewound.clocks.orbitTime, still.clocks.orbitTime);
    expect(rewound.clocks.holeSpinTime, still.clocks.holeSpinTime);
    expect(
      rewound.camera.position.distanceTo(still.camera.position),
      nearlyEquals(0),
    );
  });

  test('a drag during the rewind starts from where the rewind got to', () {
    final run = _DragRun(script);

    run.drag.startDrag();
    for (var step = 0; step < 30; step++) {
      run.drag.dragBy(10, 0);
      run.frame(frameSeconds);
    }
    final dragged = run.frame(0).clocks.orbitTime;

    run.drag.endDrag();
    for (var step = 0; step < 20; step++) {
      run.frame(frameSeconds);
    }
    final rewinding = run.frame(frameSeconds).clocks.orbitTime;

    run.drag
      ..startDrag()
      ..dragBy(7, 0);
    final draggedAgain = run.frame(0).clocks.orbitTime;

    expect(draggedAgain, greaterThan(rewinding));
    expect(draggedAgain, lessThan(dragged));
  });

  test('a press with no move stops the rewind, and after it ends, the '
      'clocks run back', () {
    final run = _DragRun(script);
    final still = run.frame(0);

    run.drag.startDrag();
    for (var step = 0; step < 30; step++) {
      run.drag.dragBy(10, 0);
      run.frame(frameSeconds);
    }

    run.drag.endDrag();
    for (var step = 0; step < 20; step++) {
      run.frame(frameSeconds);
    }
    final rewinding = run.frame(frameSeconds).clocks.orbitTime;

    run.drag.startDrag();
    for (var step = 0; step < 20; step++) {
      run.frame(frameSeconds);
    }

    expect(
      run.frame(frameSeconds).clocks.orbitTime,
      greaterThanOrEqualTo(rewinding),
    );

    run.drag.endDrag();
    for (var seconds = 0.0; seconds < 1.3; seconds += frameSeconds) {
      run.frame(frameSeconds);
    }

    expect(run.frame(frameSeconds).clocks.orbitTime, still.clocks.orbitTime);
    expect(run.drag.isTickNeeded.value, isFalse);
  });

  test('on a Landing turned on its side, a sideways drag tilts the camera '
      'up or down', () {
    final turned = ScrollScript.showing(
      Station.landing(
        Framing(
          screenPoint: ScreenPoint.fixed(Vector2(0.3, 0.36)),
          focalLength: 400,
          roll: math.pi / 2,
        ),
      ),
    );

    final run = _DragRun(turned);
    final still = run.frame(0).camera.fromTarget;

    run.drag.startDrag();
    for (var step = 0; step < 10; step++) {
      run.drag.dragBy(10, 0);
      run.frame(frameSeconds);
    }
    final dragged = run.frame(frameSeconds).camera.fromTarget;

    expect(dragged.azimuth, nearlyEquals(still.azimuth));
    expect(dragged.elevation, isNot(nearlyEquals(still.elevation)));
  });
}

/// A [LandingDragShotDecorator] over the script's shot at the page's top.
class _DragRun {
  _DragRun(this.script);

  final ScrollScript script;
  final drag = LandingDragShotDecorator(isMotionReduced: ValueNotifier(false));
  var _elapsedSeconds = 0.0;

  Shot frame(double seconds) {
    _elapsedSeconds += seconds;
    return drag.decorate(
      script.shotAt(0, spinDrift: 0),
      script: script,
      elapsedSeconds: _elapsedSeconds,
      secondsSinceLastFrame: seconds,
    );
  }
}
