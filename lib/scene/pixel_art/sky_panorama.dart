import 'dart:math' as math;
import 'dart:ui';

import '../../space/frame_snapshot.dart';

/// Where the camera looks on a panorama of the sky: a picture of all
/// directions, in which the camera's turn left or right and its tilt up or
/// down slide the picture. A star on the panorama keeps its place against the
/// other stars as the camera turns.
abstract final class SkyPanorama {
  /// Where the camera of [frame] looks on the panorama, in logical pixels:
  /// minus its yaw and minus its pitch, each times its focal length. The yaw
  /// counts whole turns, so that the panorama's pixels do not jump by a turn
  /// when the camera looks along -z.
  static Offset turnOf(FrameSnapshot frame) {
    final FrameSnapshot(:camera, :cameraYaw) = frame;
    final pitch = math.asin(camera.forward.y.clamp(-1.0, 1.0));
    return Offset(-cameraYaw, -pitch) * camera.focalLength;
  }

  /// The pixel of the screen, in logical pixels, that shows the panorama's
  /// yaw and pitch of 0 in [frame]. It can be far off the screen.
  static Offset originOn(FrameSnapshot frame) {
    final FrameSnapshot(:camera, :screen) = frame;
    final turn = turnOf(frame);
    final target = camera.targetPixel(screen);
    final (cos, sin) = (math.cos(camera.roll), math.sin(camera.roll));
    // The turn, as the screen shows it with the camera's roll.
    return Offset(
      target.x - turn.dx * cos + turn.dy * sin,
      target.y - turn.dy * cos - turn.dx * sin,
    );
  }
}

/// The uniforms of `shaders/include/panorama.glsl`.
class PanoramaUniforms {
  PanoramaUniforms(FragmentShader shader)
    : _turn = shader.getUniformVec2('uPanoramaTurn'),
      _roll = shader.getUniformVec2('uPanoramaRoll');

  final UniformVec2Slot _turn;
  final UniformVec2Slot _roll;

  void set(FrameSnapshot frame) {
    final turn = SkyPanorama.turnOf(frame);
    final roll = frame.camera.roll;
    _turn.set(turn.dx, turn.dy);
    _roll.set(math.cos(roll), math.sin(roll));
  }
}
