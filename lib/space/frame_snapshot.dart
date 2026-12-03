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
  }) : bodies = List.unmodifiable(bodies);

  FrameSnapshot.of(
    List<Body> bodies, {
    required double elapsedSeconds,
    required Clocks clocks,
    required Screen screen,
    required Camera camera,
  }) : this(
         elapsedSeconds: elapsedSeconds,
         clocks: clocks,
         screen: screen,
         camera: camera,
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

  /// In page order.
  final List<BodyPose> bodies;
}
