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
    this.twinkleStep = 0,
    this.loadingCoverOpacity = 0,
  }) : bodies = List.unmodifiable(bodies);

  FrameSnapshot.of(
    List<Body> bodies, {
    required double elapsedSeconds,
    required Clocks clocks,
    required Screen screen,
    required Camera camera,
    required FrameConfig config,
    ({FrameSnapshot frame, double opacity})? outgoingFrame,
    int twinkleStep = 0,
    double loadingCoverOpacity = 0,
  }) : this(
         elapsedSeconds: elapsedSeconds,
         clocks: clocks,
         screen: screen,
         camera: camera,
         outgoingFrame: outgoingFrame,
         config: config,
         twinkleStep: twinkleStep,
         loadingCoverOpacity: loadingCoverOpacity,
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

  /// How many times the stars have twinkled. Both frames of a crossfade get
  /// the same count, so that their stars twinkle together.
  final int twinkleStep;

  /// The share of the scene's art pixels that a cover in the loading
  /// notice's color still hides, from 0 to 1.
  final double loadingCoverOpacity;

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
