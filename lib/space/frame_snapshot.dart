import 'camera/camera.dart';
import 'clocks.dart';
import 'scene_softness.dart';
import 'system/body.dart';

/// Everything that moves, at one moment. Every reader of the frame shares
/// its mutable vectors, so nothing changes them in place.
class FrameSnapshot {
  FrameSnapshot({
    required this.elapsedSeconds,
    required this.clocks,
    required this.screen,
    required this.camera,
    required List<BodyPose> bodies,
    this.outgoingFrame,
    this.softness = SceneSoftness.sharp,
    this.isSnappingBodies = false,
  }) : bodies = List.unmodifiable(bodies);

  FrameSnapshot.of(
    List<Body> bodies, {
    required double elapsedSeconds,
    required Clocks clocks,
    required Screen screen,
    required Camera camera,
    ({FrameSnapshot frame, double opacity})? outgoingFrame,
    SceneSoftness softness = SceneSoftness.sharp,
    bool isSnappingBodies = false,
  }) : this(
         elapsedSeconds: elapsedSeconds,
         clocks: clocks,
         screen: screen,
         camera: camera,
         outgoingFrame: outgoingFrame,
         softness: softness,
         isSnappingBodies: isSnappingBodies,
         bodies: [
           for (final body in bodies)
             body.poseAt(
               orbitTime: clocks.orbitTime,
               spinTime: clocks.spinTimeOf(body),
             ),
         ],
       );

  /// The seconds that the frame loop has run. It stands still while the
  /// scene does.
  final double elapsedSeconds;

  final Clocks clocks;

  final Screen screen;
  final Camera camera;

  /// The frame that fades into this one, and how much of it still shows,
  /// from 0 to 1. Null outside a crossfade.
  final ({FrameSnapshot frame, double opacity})? outgoingFrame;

  final SceneSoftness softness;

  /// Whether pixel art moves the hole and the bodies by whole art pixels, so
  /// that they keep the same pixels as the camera moves.
  final bool isSnappingBodies;

  /// In page order.
  final List<BodyPose> bodies;
}
