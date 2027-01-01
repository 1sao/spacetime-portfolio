import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/providers.dart';
import 'package:spacetime_portfolio/scene/frame_loop.dart';
import 'package:spacetime_portfolio/scene/framing/reading_screen_geometry.dart';
import 'package:spacetime_portfolio/scene/framing/scroll_script_provider.dart';
import 'package:spacetime_portfolio/scene/page_scroll.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_shown.dart';
import 'package:spacetime_portfolio/scene/twinkle_step.dart';
import 'package:spacetime_portfolio/space/clocks.dart';
import 'package:spacetime_portfolio/space/frame_snapshot.dart';
import 'package:spacetime_portfolio/space/system/system.dart';
import 'package:spacetime_portfolio/ui/sections/about_section.dart';
import 'package:spacetime_portfolio/ui/sections/contact_section.dart';
import 'package:spacetime_portfolio/ui/sections/credits_section.dart';
import 'package:spacetime_portfolio/ui/sections/personal_section.dart';
import 'package:spacetime_portfolio/ui/sections/work_section.dart';
import 'package:spacetime_portfolio/viewport/lifecycle_resumed.dart';

import '../fake_bodies.dart';
import '../matchers.dart';
import '../pump_app.dart';
import '../space/scroll/scripts.dart';

void main() {
  testWidgets('the scene stands still once the app is not resumed', (
    tester,
  ) async {
    await pumpApp(
      tester,
      // Too narrow to show the logos of the technologies. Without this, the
      // scroll below also moves them, so an animation always runs.
      window: narrowWindow,
      isLifecycleResumed: true,
      overrides: [isSceneShownProvider.overrideWithBuild((_, _) => true)],
    );
    await tester.pump();
    final container = tester.container();
    final scroll = container.read(pageScrollControllerProvider);
    final about = container.read(scrollScriptProvider).stations[1].middleOffset;
    scroll.jumpTo(about);
    await tester.pumpAndSettle();
    // The scene moves until the visitor reads again.
    scroll.jumpTo(about + 1);
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);

    container.read(isLifecycleResumedProvider.notifier).state = false;
    // Keep the page moving. Without this, the scene would also stop because
    // the visitor reads.
    for (var frame = 0; frame < 120; frame++) {
      scroll.jumpTo(about + frame % 2);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('in a window with focus, only the disk turns on the Landing, '
      'and nothing moves while the visitor reads', (tester) async {
    await pumpApp(
      tester,
      isLifecycleResumed: true,
      overrides: [isSceneShownProvider.overrideWithBuild((_, _) => true)],
    );
    await tester.pump(const Duration(seconds: 10));
    final container = tester.container();
    Clocks clocks() =>
        container.read(frameSnapshotListenableProvider).value.clocks;
    final before = clocks();
    await tester.pump(const Duration(milliseconds: 16));
    final after = clocks();
    expect(after.holeSpinTime, greaterThan(before.holeSpinTime));
    expect(after.orbitTime, before.orbitTime);
    for (final body in fakeBodies.values) {
      expect(after.spinTimeOf(body), before.spinTimeOf(body));
    }

    final scroll = container.read(pageScrollControllerProvider);
    final work = container.read(scrollScriptProvider).stations[2].middleOffset;
    scroll.jumpTo(work);
    await tester.pump(const Duration(seconds: 10));
    // Times out if the clock ticks on every frame.
    await tester.pumpAndSettle();

    scroll.jumpTo(work + 1);
    expect(tester.hasRunningAnimations, isTrue, reason: 'scroll in a section');
    await tester.pumpAndSettle();
  });

  testWidgets('the disk stands still until the scene is shown', (tester) async {
    await pumpApp(tester, isLifecycleResumed: true);
    // Times out if the disk turns.
    await tester.pumpAndSettle();
  });

  testWidgets('a flight to the Landing starts at its first moment, also '
      'just before a twinkle step', (tester) async {
    await pumpApp(tester, isLifecycleResumed: true);
    await tester.pump();
    final container = tester.container();
    final scroll = container.read(pageScrollControllerProvider);
    scroll.jumpTo(
      container.read(scrollScriptProvider).stations[1].middleOffset,
    );
    await tester.pumpAndSettle();
    double orbitTime() =>
        container.read(frameSnapshotListenableProvider).value.clocks.orbitTime;
    final twinkleStep = container.read(twinkleStepProvider);
    final stepBefore = twinkleStep.value;
    while (twinkleStep.value == stepBefore) {
      await tester.pump(const Duration(milliseconds: 1));
    }
    // While the visitor reads, the next step is 2/3 s after this one.
    await tester.pump(const Duration(milliseconds: 660));

    unawaited(
      scroll.animateTo(
        0,
        duration: const Duration(seconds: 1),
        curve: Curves.linear,
      ),
    );
    final orbitTimeAtClick = orbitTime();
    await tester.pump(const Duration(milliseconds: 8));
    expect(orbitTime(), nearlyEquals(orbitTimeAtClick));
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(
      orbitTime(),
      isNot(nearlyEquals(orbitTimeAtClick)),
      reason: 'The flight starts before the page reaches the Landing.',
    );
    // End the scroll before the test does. pumpAndSettle would time out,
    // because the disk turns on the Landing.
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('in a window without focus, a scroll flies the camera to '
      'the section, and then the clock stops', (tester) async {
    await pumpApp(tester);
    await tester.pump();
    final container = tester.container();
    final about = container.read(scrollScriptProvider).stations[1].middleOffset;
    FrameSnapshot currentFrame() =>
        container.read(frameSnapshotListenableProvider).value;
    final atLanding = currentFrame().camera.position;

    container.read(pageScrollControllerProvider).jumpTo(about);
    // About half a second into the flight.
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final gliding = currentFrame().camera.position;
    expect(gliding.distanceTo(atLanding), greaterThan(0), reason: 'moving');
    final atAbout = container.read(scrollScriptProvider).shotAt(about).camera;
    expect(
      gliding.distanceTo(atAbout.position),
      greaterThan(1),
      reason: 'no jump',
    );

    // Times out if the clock does not stop.
    await tester.pumpAndSettle();
    // In a section, the camera sways about its target.
    expect(
      currentFrame().camera.target.distanceTo(atAbout.target),
      nearlyEquals(0),
    );
  });

  testWidgets('the two frames of a crossfade show the same stars, and the '
      'outgoing one turns on from where the current one was', (tester) async {
    await pumpApp(
      tester,
      overrides: [
        isSceneShownProvider.overrideWithBuild((_, _) => true),
        twinkleStepProvider.overrideWithValue(ValueNotifier(3)),
      ],
    );
    await tester.pumpAndSettle();
    final container = tester.container();
    final stations = container.read(scrollScriptProvider).stations;
    FrameSnapshot currentFrame() =>
        container.read(frameSnapshotListenableProvider).value;
    final scroll = container.read(pageScrollControllerProvider);
    scroll.jumpTo(stations[1].middleOffset);
    await tester.pumpAndSettle();
    final beforeFade = currentFrame();

    scroll.jumpTo(stations[2].middleOffset);
    while (currentFrame().outgoingFrame == null) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final frame = currentFrame();
    final (frame: outgoing, opacity: _) = frame.outgoingFrame!;
    expect(outgoing.twinkleStep, 3);
    expect(frame.twinkleStep, 3);
    expect(
      outgoing.camera.yaw,
      nearlyEquals(beforeFade.camera.yaw),
      reason: 'The outgoing view is the one shown before the fade.',
    );
  });

  testWidgets('while the scene stands still, a resize to a phone frames '
      'the Landing as a column', (tester) async {
    await pumpApp(
      tester,
      overrides: [isSceneShownProvider.overrideWithBuild((_, _) => true)],
    );
    // Wait until the camera arrives.
    await tester.pumpAndSettle();
    FrameSnapshot currentFrame() =>
        tester.container().read(frameSnapshotListenableProvider).value;
    expect(currentFrame().camera.roll, 0);

    tester.view.physicalSize = narrowWindow;
    await tester.pump();
    expect(currentFrame().camera.roll, math.pi / 2);
  });

  for (final window in [wideWindow, narrowWindow]) {
    final width = '${window.width.toInt()} px wide';

    testWidgets('once the camera arrives, each section\'s station frames '
        'its body, or the hole, $width', (tester) async {
      await pumpApp(tester, window: window);
      await tester.pump();
      final container = tester.container();
      final scroll = container.read(pageScrollControllerProvider);
      final stations = container.read(scrollScriptProvider).stations;
      final sections = container.read(sectionsProvider);
      for (final (index, section) in sections.indexed) {
        scroll.jumpTo(stations[index + 1].middleOffset);
        // Wait until the camera arrives.
        await tester.pumpAndSettle();
        final frame = container.read(frameSnapshotListenableProvider).value;
        final reason = section.id.name;
        switch (fakeBodies[section.id]) {
          case final body?:
            expect(
              frame.camera.target.distanceTo(
                body.positionAt(frame.clocks.orbitTime),
              ),
              nearlyEquals(0),
              reason: reason,
            );
          case null:
            expect(frame.camera.target.length, nearlyEquals(0), reason: reason);
            expect(
              frame.camera.position.length,
              nearlyEquals(holeViewpoint.distance),
              reason: reason,
            );
        }
      }
    });

    testWidgets('the page reports where its sections start and end, also '
        'after the text grows, $width', (tester) async {
      await pumpArrivedApp(tester, window: window);
      final container = tester.container();

      List<double> edgesOnScreen() => [
        for (final type in [
          AboutSection,
          WorkSection,
          PersonalSection,
          ContactSection,
          CreditsSection,
        ]) ...[
          tester.getRect(find.byType(type)).top,
          tester.getRect(find.byType(type)).bottom,
        ],
      ];

      void expectReportedEdges(List<double> edges) => expect([
        for (final section
            in container
                .read(measuredReadingScreenGeometryProvider)!
                .sections) ...[section.top, section.bottom],
      ], edges.map(nearlyEquals));

      final edgesBefore = edgesOnScreen();
      expectReportedEdges(edgesBefore);

      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pump();
      await tester.pump();
      expect(edgesOnScreen(), isNot(edgesBefore));
      expectReportedEdges(edgesOnScreen());
    });
  }
}
