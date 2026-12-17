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
    this.outgoingFrame,
    this.config = const FrameConfig(),
  }) : bodies = List.unmodifiable(bodies);

  FrameSnapshot.of(
    List<Body> bodies, {
    required double elapsedSeconds,
    required Clocks clocks,
    required Screen screen,
    required Camera camera,
    ({FrameSnapshot frame, double opacity})? outgoingFrame,
    FrameConfig config = const FrameConfig(),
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
  const FrameConfig({this.isSnappingBodies = false, this.isReading = false});

  /// Whether the scene keeps the pixels of the hole and the bodies the same as
  /// the camera moves. True while the Landing shows.
  final bool isSnappingBodies;

  /// Whether the visitor reads a section. The stars twinkle slower then.
  final bool isReading;
}
