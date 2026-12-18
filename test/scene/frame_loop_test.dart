import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/providers.dart';
import 'package:spacetime_portfolio/scene/frame_loop.dart';
import 'package:spacetime_portfolio/scene/framing/reading_screen_geometry.dart';
import 'package:spacetime_portfolio/scene/framing/scroll_script_provider.dart';
import 'package:spacetime_portfolio/scene/page_scroll.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_shown.dart';
import 'package:spacetime_portfolio/space/frame_snapshot.dart';
import 'package:spacetime_portfolio/space/scroll/section_span.dart';
import 'package:spacetime_portfolio/space/system/system.dart';
import 'package:spacetime_portfolio/ui/sections/about_section.dart';
import 'package:spacetime_portfolio/ui/sections/contact_section.dart';
import 'package:spacetime_portfolio/ui/sections/credits_section.dart';
import 'package:spacetime_portfolio/ui/sections/personal_section.dart';
import 'package:spacetime_portfolio/ui/sections/work_section.dart';

import '../fake_bodies.dart';
import '../matchers.dart';
import '../pump_app.dart';
import '../space/scroll/scripts.dart';

void main() {
  testWidgets('the scene stands still while the app is not resumed', (
    tester,
  ) async {
    final container = ProviderContainer.test(
      overrides: [...fakeOverrides, sceneNeverLoads],
    );
    // Disposed here, not in the container's own teardown, which runs after
    // Flutter fails a test that ends with a ticker running.
    try {
      final binding = tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final currentFrame = container.startFrameLoop();

      await tester.runSceneFor(seconds: 1);
      expect(currentFrame.value.elapsedSeconds, 1);

      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump(const Duration(seconds: 5));
      expect(currentFrame.value.elapsedSeconds, 1, reason: 'paused');

      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.runSceneFor(seconds: 1);
      expect(
        currentFrame.value.elapsedSeconds,
        2,
        reason: 'resumed where it stopped',
      );
    } finally {
      container.dispose();
    }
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
    final atAbout = container
        .read(scrollScriptProvider)
        .shotAt(about, spinDrift: 0)
        .camera;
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
      overrides: [isSceneShownProvider.overrideWithBuild((_, _) => true)],
    );
    await tester.pumpAndSettle();
    final container = tester.container();
    final stations = container.read(scrollScriptProvider).stations;
    FrameSnapshot currentFrame() =>
        container.read(frameSnapshotListenableProvider).value;
    final scroll = container.read(pageScrollControllerProvider);
    scroll.jumpTo(stations[1].middleOffset);
    await tester.pumpAndSettle();
    // Long enough for the stars to have changed.
    await tester.runSceneFor(seconds: 2);
    final beforeFade = currentFrame();
    expect(beforeFade.twinkleStep, greaterThan(0));

    scroll.jumpTo(stations[2].middleOffset);
    while (currentFrame().outgoingFrame == null) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final frame = currentFrame();
    final (frame: outgoing, opacity: _) = frame.outgoingFrame!;
    expect(outgoing.twinkleStep, frame.twinkleStep);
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
      await pumpApp(tester, window: window);
      await tester.pump();
      final container = tester.container();

      List<SectionSpan> sectionsOnScreen() => [
        for (final type in [
          AboutSection,
          WorkSection,
          PersonalSection,
          ContactSection,
          CreditsSection,
        ])
          SectionSpan(
            top: tester.getRect(find.byType(type)).top,
            bottom: tester.getRect(find.byType(type)).bottom,
          ),
      ];

      final sectionsBefore = sectionsOnScreen();
      expect(
        container.read(measuredReadingScreenGeometryProvider)!.sections,
        sectionsBefore,
      );

      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pump();
      await tester.pump();
      expect(sectionsOnScreen(), isNot(sectionsBefore));
      expect(
        container.read(measuredReadingScreenGeometryProvider)!.sections,
        sectionsOnScreen(),
      );
    });
  }
}

extension on ProviderContainer {
  /// Starts the frame loop, and gives its current frame.
  ValueListenable<FrameSnapshot> startFrameLoop() =>
      listen(frameSnapshotListenableProvider, (_, _) {}).read();
}

extension on WidgetTester {
  /// Pumps a first frame, which starts the ticker, then a frame [seconds]
  /// later.
  Future<void> runSceneFor({required double seconds}) async {
    await pump();
    await pump(Duration(microseconds: (seconds * 1e6).round()));
  }
}
