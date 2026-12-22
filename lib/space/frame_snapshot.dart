import 'camera/camera.dart';
import 'clocks.dart';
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
    required this.config,
    this.outgoingFrame,
  }) : bodies = List.unmodifiable(bodies);

  FrameSnapshot.of(
    List<Body> bodies, {
    required double elapsedSeconds,
    required Clocks clocks,
    required Screen screen,
    required Camera camera,
    required FrameConfig config,
    ({FrameSnapshot frame, double opacity})? outgoingFrame,
  }) : this(
         elapsedSeconds: elapsedSeconds,
         clocks: clocks,
         screen: screen,
         camera: camera,
         outgoingFrame: outgoingFrame,
         config: config,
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

  final FrameConfig config;

  /// In page order.
  final List<BodyPose> bodies;
}

/// How the scene draws a frame, apart from what the frame shows.
class FrameConfig {
  const FrameConfig({
    this.isSnappingBodies = false,
    required this.skyFocalLength,
  });

  /// Whether the scene keeps the pixels of the hole and the bodies the same as
  /// the camera moves. True while the Landing shows.
  final bool isSnappingBodies;

  /// The focal length that the stars are placed for. It stays the same
  /// between framings.
  final double skyFocalLength;
}
