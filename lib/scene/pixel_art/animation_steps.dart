import '../../space/clocks.dart';
import '../../space/frame_snapshot.dart';
import '../../space/system/body.dart';

/// Holds how far the disk and the planets have turned for a few frames, as a
/// drawn animation does. The camera and the orbits stay smooth.
class AnimationSteps {
  static const _stepsPerSecond = 8;

  int? _step;
  late Clocks _clocks;
  late List<double> _spinAngles;

  FrameSnapshot of(FrameSnapshot frame) {
    final step = (frame.elapsedSeconds * _stepsPerSecond).floor();
    if (step != _step) {
      _step = step;
      _clocks = frame.clocks;
      _spinAngles = [for (final body in frame.bodies) body.spinAngle];
    }
    return FrameSnapshot(
      elapsedSeconds: frame.elapsedSeconds,
      clocks: _clocks,
      screen: frame.screen,
      camera: frame.camera,
      outgoingFrame: frame.outgoingFrame,
      softness: frame.softness,
      bodies: [
        for (final (index, body) in frame.bodies.indexed)
          BodyPose(
            sphere: body.sphere,
            reach: body.reach,
            spinAxis: body.spinAxis,
            spinAngle: _spinAngles[index],
          ),
      ],
    );
  }
}
