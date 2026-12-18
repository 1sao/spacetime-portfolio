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
        return shot.frameOf(
          bodiesInPageOrder,
          elapsedSeconds: elapsedSeconds,
          screen: screen,
          config: FrameConfig(
            isSnappingBodies: script.isLandingAt(scroll.pageOffset.value),
            skyFocalLength: skyFocalLength,
          ),
          twinkleStep: twinkleStep,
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

extension on Shot {
  /// This shot's frame, and its outgoing shot's frame, which shares its
  /// time, config and twinkles.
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
    loadingCoverOpacity: loadingCoverOpacity,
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
