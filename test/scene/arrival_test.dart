import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/frame_loop.dart';
import 'package:spacetime_portfolio/scene/framing/scroll_script_provider.dart';
import 'package:spacetime_portfolio/scene/page_scroll.dart';
import 'package:spacetime_portfolio/scene/render/layered_scene_renderer.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_detail.dart';
import 'package:spacetime_portfolio/scene/shots/landing_drag_shot_decorator_provider.dart';
import 'package:spacetime_portfolio/space/camera/camera.dart';
import 'package:spacetime_portfolio/space/frame_snapshot.dart';
import 'package:spacetime_portfolio/ui/reading/heading.dart';

import '../matchers.dart';
import '../pump_app.dart';

void main() {
  testWidgets('in a window without focus, the camera arrives at the Landing, '
      'the bodies line up, the disk turns, and then the clock stops', (
    tester,
  ) async {
    await tester.startArrival();
    expect(
      tester.camera.forward.distanceTo(tester.landingCamera.forward),
      greaterThan(0.1),
    );
    expect(tester.orbitTime, lessThan(0));
    expect(tester.holeSpinTime, lessThan(0));

    // Times out if the clock does not stop.
    await tester.pumpAndSettle();
    expect(
      tester.camera.forward.distanceTo(tester.landingCamera.forward),
      nearlyEquals(0),
    );
    expect(tester.orbitTime, 0);
    expect(tester.holeSpinTime, 0);
  });

  testWidgets('a scroll during the flight to a section does not make the '
      'camera jump while the bodies line up', (tester) async {
    await tester.startArrival();
    Future<double> turnInNextFrame() async {
      final before = tester.camera.forward;
      await tester.pump(const Duration(milliseconds: 16));
      return tester.camera.forward.angleTo(before);
    }

    await tester.tapAt(tester.getCenter(find.byType(Heading).first));
    for (var frame = 0; frame < 50; frame++) {
      await turnInNextFrame();
    }
    final lastTurn = await turnInNextFrame();
    final scroll = tester.container().read(pageScrollControllerProvider);
    scroll.jumpTo(scroll.offset + 8);
    expect(await turnInNextFrame(), lessThan(2 * lastTurn));
    await tester.pumpAndSettle();
  });

  testWidgets('a resize during the arrival does not restart it', (
    tester,
  ) async {
    await tester.startArrival();
    final atStart = tester.angleToLanding;
    for (var frame = 0; frame < 60; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    tester.view.physicalSize = const Size(1300, 800);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.angleToLanding, inExclusiveRange(0.01, 0.5 * atStart));
  });

  testWidgets('during a drag and the arrival, the camera stays at the '
      "Landing's distance from the hole", (tester) async {
    await tester.startArrival();
    final drag = tester.container().read(landingDragShotDecoratorProvider)
      ..startDrag();
    for (var frame = 0; frame < 20; frame++) {
      drag.dragBy(10, 4);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(
      tester.camera.position.distanceTo(tester.landingCamera.position),
      greaterThan(0.1),
      reason: 'dragged',
    );
    expect(tester.angleToLanding, greaterThan(0.01), reason: 'arriving');
    expect(
      tester.camera.position.length,
      nearlyEquals(tester.landingCamera.position.length),
    );
    drag.endDrag();
    await tester.pumpAndSettle();
  });
}

extension on WidgetTester {
  Future<void> startArrival() async {
    await pumpApp(this, loadsBlankScene: true);
    // The scene's shaders load outside the test's fake time.
    await runAsync(
      () => container().read(
        layeredSceneRendererProvider(SceneDetail.full).future,
      ),
    );
    await pump();
    await pump(const Duration(milliseconds: 16));
  }

  FrameSnapshot get frame =>
      container().read(frameSnapshotListenableProvider).value;

  Camera get camera => frame.camera;

  double get orbitTime => frame.clocks.orbitTime;

  double get holeSpinTime => frame.clocks.holeSpinTime;

  Camera get landingCamera =>
      container().read(scrollScriptProvider).shotAt(0).camera;

  /// How far the camera's view is from the Landing's, in rad.
  double get angleToLanding => camera.forward.angleTo(landingCamera.forward);
}
