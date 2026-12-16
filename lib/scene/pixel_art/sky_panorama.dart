import 'dart:math' as math;
import 'dart:ui';

import '../../space/camera/camera.dart';
import '../../space/frame_snapshot.dart';
import '../render/shader/checked_uniforms.dart';

/// Where the camera looks on a panorama of the sky: a picture of all
/// directions, in which the camera's turn left or right and its tilt up or
/// down slide the picture. A star on the panorama keeps its place against the
/// other stars as the camera turns.
class SkyPanorama {
  /// The camera's last yaw, in rad, with whole turns counted.
  double? _yaw;

  /// Where [camera] looks on the panorama, in logical pixels: minus its yaw
  /// and minus its pitch, each times its focal length.
  Offset turnOf(Camera camera) {
    final forward = camera.forward;
    final wrappedYaw = math.atan2(forward.x, forward.z);
    final lastYaw = _yaw ?? wrappedYaw;
    // Count whole turns. Without this, the panorama slides by a whole turn,
    // and its pixels jump, when the camera looks along -z.
    final yaw =
        lastYaw + (wrappedYaw - lastYaw + math.pi) % (2 * math.pi) - math.pi;
    _yaw = yaw;
    final pitch = math.asin(forward.y.clamp(-1.0, 1.0));
    return Offset(-yaw, -pitch) * camera.focalLength;
  }

  /// The pixel of the screen, in logical pixels, that shows the panorama's
  /// yaw and pitch of 0 when the camera looks at [turn] of it. It can be far
  /// off the screen.
  static Offset originOn(FrameSnapshot frame, Offset turn) {
    final FrameSnapshot(:camera, :screen) = frame;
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
    : _isPanorama = shader.getSingleUniformFloat('uIsPanorama'),
      _turn = shader.getUniformVec2('uPanoramaTurn'),
      _roll = shader.getUniformVec2('uPanoramaRoll');

  final UniformFloatSlot _isPanorama;
  final UniformVec2Slot _turn;
  final UniformVec2Slot _roll;

  /// [turn] is [SkyPanorama.turnOf] [camera]. Null shows the sky in
  /// perspective.
  void set(Camera camera, Offset? turn) {
    _isPanorama.set(turn == null ? 0 : 1);
    _turn.set(turn?.dx ?? 0, turn?.dy ?? 0);
    _roll.set(math.cos(camera.roll), math.sin(camera.roll));
  }
}
