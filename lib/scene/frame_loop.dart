import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../space/camera/camera.dart';
import '../space/frame_snapshot.dart';
import '../space/scroll/scroll_script.dart';
import '../space/system/body.dart';
import 'framing/scene_screen.dart';
import 'framing/scroll_script_provider.dart';
import 'page_scroll.dart';
import 'scene_clock.dart';
import 'shot_decorators_provider.dart';
import 'softness.dart';

/// The provider changes only with the layout, so a painter listens to the
/// listenable, which the clock, the scroll and the default softness set.
final frameSnapshotListenableProvider =
    Provider.autoDispose<ValueListenable<FrameSnapshot>>((ref) {
      final clock = ref.watch(sceneClockProvider);
      final scroll = ref.watch(pageScrollControllerProvider);
      final script = ref.watch(scrollScriptProvider);
      final shotDecorators = ref.watch(shotDecoratorsProvider);
      final screen = ref.watch(sceneScreenProvider);
      final defaultSoftness = ref.watch(defaultSceneSoftnessProvider);
      final bodiesInPageOrder = ref
          .watch(bodiesBySectionProvider)
          .values
          .toList();

      var lastElapsedSeconds = clock.value.elapsedSeconds;

      FrameSnapshot currentSnapshot() {
        final SceneTime(:elapsedSeconds, :spinDrift) = clock.value;
        final shot = shotDecorators.fold(
          script
              .shotAt(scroll.pageOffset.value, spinDrift: spinDrift)
              .copyWith(softness: defaultSoftness.value),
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
        );
      }

      final currentFrame = ValueNotifier(currentSnapshot());
      void showNewFrame() => currentFrame.value = currentSnapshot();

      final changes = Listenable.merge([clock, scroll, defaultSoftness]);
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
  FrameSnapshot frameOf(
    List<Body> bodies, {
    required double elapsedSeconds,
    required Screen screen,
  }) => FrameSnapshot.of(
    bodies,
    elapsedSeconds: elapsedSeconds,
    clocks: clocks,
    screen: screen,
    camera: camera,
    softness: softness,
    outgoingFrame: switch (outgoingShot) {
      (:final shot, :final opacity) => (
        frame: shot.frameOf(
          bodies,
          elapsedSeconds: elapsedSeconds,
          screen: screen,
        ),
        opacity: opacity,
      ),
      null => null,
    },
  );
}
