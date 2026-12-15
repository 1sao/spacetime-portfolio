import '../../space/clocks.dart';
import '../../space/frame_snapshot.dart';
import '../../space/system/body.dart';

/// Holds how far the disk and the planets have turned for a few frames, as a
/// drawn animation does. The camera and the orbits stay smooth.
class AnimationSteps {
  static const _stepsPerSecond = 8;

  _HeldTurns? _turns;

  /// Those of the frame that fades out.
  _HeldTurns? _outgoingTurns;

  FrameSnapshot of(FrameSnapshot frame) {
    final outgoing = frame.outgoingFrame;
    if (outgoing == null) {
      _outgoingTurns = null;
    } else if (_outgoingTurns == null) {
      // The frame that was alone until now starts to fade out.
      _outgoingTurns = _turns;
      _turns = null;
    }
    final step = (frame.elapsedSeconds * _stepsPerSecond).floor();
    final turns = _turns = _turns.at(step, frame);
    if (outgoing == null) return frame.withTurns(turns);
    final outgoingTurns = _outgoingTurns = _outgoingTurns.at(
      step,
      outgoing.frame,
    );
    return frame.withTurns(
      turns,
      outgoingFrame: (
        frame: outgoing.frame.withTurns(outgoingTurns),
        opacity: outgoing.opacity,
      ),
    );
  }
}

class _HeldTurns {
  _HeldTurns(this.step, FrameSnapshot frame)
    : clocks = frame.clocks,
      spinAngles = [for (final body in frame.bodies) body.spinAngle];

  final int step;
  final Clocks clocks;
  final List<double> spinAngles;
}

extension on _HeldTurns? {
  _HeldTurns at(int step, FrameSnapshot frame) => switch (this) {
    final turns? when turns.step == step => turns,
    _ => _HeldTurns(step, frame),
  };
}

extension on FrameSnapshot {
  FrameSnapshot withTurns(
    _HeldTurns turns, {
    ({FrameSnapshot frame, double opacity})? outgoingFrame,
  }) => FrameSnapshot(
    elapsedSeconds: elapsedSeconds,
    clocks: turns.clocks,
    screen: screen,
    camera: camera,
    outgoingFrame: outgoingFrame,
    softness: softness,
    bodies: [
      for (final (index, body) in bodies.indexed)
        BodyPose(
          sphere: body.sphere,
          reach: body.reach,
          spinAxis: body.spinAxis,
          spinAngle: turns.spinAngles[index],
        ),
    ],
  );
}
