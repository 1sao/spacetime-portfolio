import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../space/camera/camera.dart';
import '../space/frame_snapshot.dart';
import '../space/scene_softness.dart';
import '../space/scroll/scroll_script.dart';
import '../space/system/body.dart';
import 'framing/scene_screen.dart';
import 'framing/scroll_script_provider.dart';
import 'page_scroll.dart';
import 'pixel_art/pixel_art.dart';
import 'scene_clock.dart';
import 'shots/shot_decorators_provider.dart';
import 'softness/section_softness.dart';
import 'softness/softness.dart';

/// The provider changes only with the layout, so a painter listens to the
/// listenable, which the clock, the scroll and the softness settings set.
final frameSnapshotListenableProvider =
    Provider.autoDispose<ValueListenable<FrameSnapshot>>((ref) {
      final clock = ref.watch(sceneClockProvider);
      final scroll = ref.watch(pageScrollControllerProvider);
      final script = ref.watch(scrollScriptProvider);
      final shotDecorators = ref.watch(shotDecoratorsProvider);
      final screen = ref.watch(sceneScreenProvider);
      final defaultSoftness = ref.watch(defaultSceneSoftnessProvider);
      final sectionSoftness = ref.watch(sectionSoftnessProvider);
      final canSoften = ref.watch(canSoftenSceneProvider);
      final hasSnapping = ref.watch(
        pixelArtProvider.select(
          (pixelArt) =>
              pixelArt?.effects.contains(PixelArtEffect.snapping) ?? false,
        ),
      );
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
        // From the shot's scroll time, which a flight from the Landing moves.
        final departureSoftness = sectionSoftness.value.at(
          script.landingDepartureFractionAt(shot.clocks.scrollTime),
        );
        final softness = shot.softness.atLeastAsSoftAs(departureSoftness);
        final isLandingShown =
            scroll.pageOffset.value <= script.landingEndScrollOffset;
        return shot
            .copyWith(softness: canSoften ? softness : SceneSoftness.sharp)
            .frameOf(
              bodiesInPageOrder,
              elapsedSeconds: elapsedSeconds,
              screen: screen,
              isSnappingBodies: hasSnapping && isLandingShown,
            );
      }

      final currentFrame = ValueNotifier(currentSnapshot());
      void showNewFrame() => currentFrame.value = currentSnapshot();

      final changes = Listenable.merge([
        clock,
        scroll,
        defaultSoftness,
        sectionSoftness,
      ]);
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
    required bool isSnappingBodies,
  }) => FrameSnapshot.of(
    bodies,
    elapsedSeconds: elapsedSeconds,
    clocks: clocks,
    screen: screen,
    camera: camera,
    softness: softness,
    isSnappingBodies: isSnappingBodies,
    outgoingFrame: switch (outgoingShot) {
      (:final shot, :final opacity) => (
        frame: shot.frameOf(
          bodies,
          elapsedSeconds: elapsedSeconds,
          screen: screen,
          isSnappingBodies: isSnappingBodies,
        ),
        opacity: opacity,
      ),
      null => null,
    },
  );
}
