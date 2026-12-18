import 'dart:math' as math;
import 'dart:ui';

import '../../../space/frame_snapshot.dart';
import '../../pixel_art/sky/sky_panorama.dart';

/// The uniforms of `shaders/include/sky/panorama.glsl`.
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
