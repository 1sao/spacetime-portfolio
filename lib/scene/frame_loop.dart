import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../space/frame_snapshot.dart';
import '../space/scroll/scroll_script.dart';
import 'framing/focal_lengths.dart';
import 'framing/scene_screen.dart';
import 'framing/scroll_script_provider.dart';
import 'page_scroll.dart';
import 'scene_clock.dart';
import 'shots/shot_decorators_provider.dart';

/// The provider changes only with the layout, so a painter listens to the
/// listenable, which the clock and the scroll set.
final frameSnapshotListenableProvider =
    Provider.autoDispose<ValueListenable<FrameSnapshot>>((ref) {
      final clock = ref.watch(sceneClockProvider);
      final scroll = ref.watch(pageScrollControllerProvider);
      final script = ref.watch(scrollScriptProvider);
      final shotDecorators = ref.watch(shotDecoratorsProvider);
      final screen = ref.watch(sceneScreenProvider);
      final skyFocalLength = ref.watch(
        focalLengthsProvider.select((focalLengths) => focalLengths.sky),
      );
      final bodiesInPageOrder = ref
          .watch(bodiesBySectionProvider)
          .values
          .toList();

      var lastElapsedSeconds = clock.value.elapsedSeconds;

      FrameSnapshot frameOf(
        Shot shot, {
        required double elapsedSeconds,
        required int twinkleStep,
        ({FrameSnapshot frame, double opacity})? outgoingFrame,
      }) => FrameSnapshot.of(
        bodiesInPageOrder,
        elapsedSeconds: elapsedSeconds,
        clocks: shot.clocks,
        screen: screen,
        camera: shot.camera,
        outgoingFrame: outgoingFrame,
        config: FrameConfig(
          isSnappingBodies: script.isLandingAt(scroll.pageOffset.value),
          skyFocalLength: skyFocalLength,
        ),
        twinkleStep: twinkleStep,
      );

      FrameSnapshot currentSnapshot() {
        final SceneTime(:elapsedSeconds, :spinDrift, :twinkleStep) =
            clock.value;
        final shot = shotDecorators.fold(
          script.shotAt(scroll.pageOffset.value, spinDrift: spinDrift),
          (shot, decorator) => decorator.decorate(
            shot,
            script: script,
            elapsedSeconds: elapsedSeconds,
            secondsSinceLastFrame: elapsedSeconds - lastElapsedSeconds,
          ),
        );
        lastElapsedSeconds = elapsedSeconds;
        final outgoingFrame = switch (shot.outgoingShot) {
          (shot: final outgoing, :final opacity) => (
            frame: frameOf(
              outgoing,
              elapsedSeconds: elapsedSeconds,
              twinkleStep: twinkleStep,
            ),
            opacity: opacity,
          ),
          null => null,
        };
        return frameOf(
          shot,
          elapsedSeconds: elapsedSeconds,
          twinkleStep: twinkleStep,
          outgoingFrame: outgoingFrame,
        );
      }

      final currentFrame = ValueNotifier(currentSnapshot());
      void showNewFrame() => currentFrame.value = currentSnapshot();

      final changes = Listenable.merge([clock, scroll]);
      changes.addListener(showNewFrame);
      for (final decorator in shotDecorators) {
        clock.addTickReason(decorator.isTickNeeded);
      }
      ref.onDispose(() {
        for (final decorator in shotDecorators) {
          clock.removeTickReason(decorator.isTickNeeded);
        }
        changes.removeListener(showNewFrame);
        currentFrame.dispose();
      });
      return currentFrame;
    });
