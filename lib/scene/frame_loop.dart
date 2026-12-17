import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../space/frame_snapshot.dart';
import '../space/scroll/scroll_script.dart';
import 'framing/focal_lengths.dart';
import 'framing/scene_screen.dart';
import 'framing/scroll_script_provider.dart';
import 'is_reading.dart';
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
      final isReading = ref.watch(isReadingProvider);
      final skyFocalLength = ref.watch(
        focalLengthsProvider.select((focalLengths) => focalLengths.sky),
      );
      final bodiesInPageOrder = ref
          .watch(bodiesBySectionProvider)
          .values
          .toList();

      var lastElapsedSeconds = clock.value.elapsedSeconds;
      final twinkles = _Twinkles();
      double? lastYaw;
      double? lastOutgoingYaw;

      FrameSnapshot frameOf(
        Shot shot, {
        required double elapsedSeconds,
        required double cameraYaw,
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
        cameraYaw: cameraYaw,
        twinkleStep: twinkleStep,
      );

      FrameSnapshot currentSnapshot() {
        final SceneTime(:elapsedSeconds, :spinDrift) = clock.value;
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
        final twinkleStep = twinkles.advanceTo(
          elapsedSeconds,
          isReading: isReading.value,
        );
        // Count the outgoing view's turns from its own last yaw. On the first
        // frame of a crossfade, it has none: it was the current view until
        // then, so its turns go on from the current view's last yaw.
        final yawBeforeFade = lastOutgoingYaw ?? lastYaw;
        final yaw = lastYaw = shot.camera.yaw.withTurnsNear(lastYaw);
        ({FrameSnapshot frame, double opacity})? outgoingFrame;
        lastOutgoingYaw = null;
        if (shot.outgoingShot case (shot: final outgoing, :final opacity)) {
          final outgoingYaw = lastOutgoingYaw = outgoing.camera.yaw
              .withTurnsNear(yawBeforeFade);
          outgoingFrame = (
            frame: frameOf(
              outgoing,
              elapsedSeconds: elapsedSeconds,
              cameraYaw: outgoingYaw,
              twinkleStep: twinkleStep,
            ),
            opacity: opacity,
          );
        }
        return frameOf(
          shot,
          elapsedSeconds: elapsedSeconds,
          cameraYaw: yaw,
          twinkleStep: twinkleStep,
          outgoingFrame: outgoingFrame,
        );
      }

      final currentFrame = ValueNotifier(currentSnapshot());
      void showNewFrame() => currentFrame.value = currentSnapshot();

      final changes = Listenable.merge([clock, scroll, isReading]);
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

extension on double {
  /// This angle, in rad, plus the whole turns that bring it nearest to
  /// [angle]. When [angle] is null, this angle.
  double withTurnsNear(double? angle) => switch (angle) {
    final angle? => angle + (this - angle + math.pi) % (2 * math.pi) - math.pi,
    null => this,
  };
}

/// Adds up the stars' twinkles frame by frame, because the rate changes when
/// the visitor starts or stops reading. The elapsed time times the rate would
/// jump at each change.
class _Twinkles {
  static const _perSecond = 6.0;
  static const _perSecondWhileReading = 1.5;

  var _twinkles = 0.0;
  double? _lastSeconds;

  /// Adds the twinkles up to [elapsedSeconds], at the rate for [isReading],
  /// and returns the whole twinkles so far.
  int advanceTo(double elapsedSeconds, {required bool isReading}) {
    final lastSeconds = _lastSeconds ?? elapsedSeconds;
    final perSecond = isReading ? _perSecondWhileReading : _perSecond;
    _twinkles += math.max(elapsedSeconds - lastSeconds, 0) * perSecond;
    _lastSeconds = math.max(elapsedSeconds, lastSeconds);
    return _twinkles.floor();
  }
}
