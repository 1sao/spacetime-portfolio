import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../space/camera/camera.dart';
import '../space/frame_snapshot.dart';
import '../space/scroll/scroll_script.dart';
import '../space/system/body.dart';
import 'framing/focal_lengths.dart';
import 'framing/scene_screen.dart';
import 'framing/scroll_script_provider.dart';
import 'page_scroll.dart';
import 'ref_value_listenable.dart';
import 'render/loading/scene_detail.dart';
import 'render/loading/scene_shown.dart';
import 'scene_clock.dart';
import 'shots/shot_decorators_provider.dart';
import 'twinkle_step.dart';

/// The provider changes only with the layout, so a painter listens to the
/// listenable, which the clock, the scroll and the twinkle set.
final frameSnapshotListenableProvider =
    Provider.autoDispose<ValueListenable<FrameSnapshot>>((ref) {
      final clock = ref.watch(sceneClockProvider);
      final twinkleStep = ref.watch(twinkleStepProvider);
      final scroll = ref.watch(pageScrollControllerProvider);
      final script = ref.watch(scrollScriptProvider);
      final shotDecorators = ref.watch(shotDecoratorsProvider);
      final screen = ref.watch(sceneScreenProvider);
      final skyFocalLength = ref.watch(
        focalLengthsProvider.select((focalLengths) => focalLengths.sky),
      );
      final isSceneShown = ref.valueListenable(
        isSceneShownProvider(SceneDetail.full),
      );
      final bodiesInPageOrder = ref
          .watch(bodiesBySectionProvider)
          .values
          .toList();

      var lastElapsedSeconds = clock.value;

      FrameSnapshot currentSnapshot() {
        final elapsedSeconds = clock.value;
        final shot = shotDecorators.fold(
          script.shotAt(scroll.pageOffset.value),
          (shot, decorator) => decorator.decorate(
            shot,
            script: script,
            elapsedSeconds: elapsedSeconds,
            secondsSinceLastFrame: elapsedSeconds - lastElapsedSeconds,
          ),
        );
        lastElapsedSeconds = elapsedSeconds;
        return shot.frameOf(
          bodiesInPageOrder,
          elapsedSeconds: elapsedSeconds,
          screen: screen,
          config: FrameConfig(
            skyFocalLength: skyFocalLength,
            // Draw every body while the loading notice shows, so that its
            // shader compiles then. Without this, the arrival stutters when the
            // first body of a kind comes into view.
            drawsOffScreenBodies: !isSceneShown.value,
          ),
          twinkleStep: twinkleStep.value,
        );
      }

      final currentFrame = ValueNotifier(currentSnapshot());
      void showNewFrame() => currentFrame.value = currentSnapshot();

      final changes = Listenable.merge([clock, scroll, twinkleStep]);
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

extension on Shot {
  /// This shot's frame, and its outgoing shot's frame, which shares its
  /// time, config and twinkle step.
  FrameSnapshot frameOf(
    List<Body> bodies, {
    required double elapsedSeconds,
    required Screen screen,
    required FrameConfig config,
    required int twinkleStep,
  }) => FrameSnapshot.of(
    bodies,
    elapsedSeconds: elapsedSeconds,
    clocks: clocks,
    screen: screen,
    camera: camera,
    config: config,
    twinkleStep: twinkleStep,
    outgoingFrame: switch (outgoingShot) {
      (:final shot, :final opacity) => (
        frame: shot.frameOf(
          bodies,
          elapsedSeconds: elapsedSeconds,
          screen: screen,
          config: config,
          twinkleStep: twinkleStep,
        ),
        opacity: opacity,
      ),
      null => null,
    },
  );
}
