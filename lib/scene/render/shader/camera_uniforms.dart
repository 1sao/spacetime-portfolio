import 'dart:ui';

import 'package:vector_math/vector_math_64.dart';

import '../../../space/frame_snapshot.dart';
import '../../pixel_art/pixel_grid.dart';
import '../scene_resolution.dart';
import 'checked_uniforms.dart';
import 'uniform_values.dart';

/// The uniforms of `shaders/include/camera.glsl`.
class CameraUniforms {
  CameraUniforms(FragmentShader shader)
    : _targetPixel = shader.getUniformVec2('uTargetPixel'),
      _pixelRatio = shader.getSingleUniformFloat('uPixelRatio'),
      _scale = shader.getSingleUniformFloat('uScale'),
      _border = shader.getSingleUniformFloat('uBorder'),
      _focalLength = shader.getSingleUniformFloat('uFocalLength'),
      _position = shader.getUniformVec3('uCamera'),
      _forward = shader.getUniformVec3('uForward'),
      _right = shader.getUniformVec3('uRight'),
      _up = shader.getUniformVec3('uUp');

  final UniformVec2Slot _targetPixel;
  final UniformFloatSlot _pixelRatio;
  final UniformFloatSlot _scale;
  final UniformFloatSlot _border;
  final UniformFloatSlot _focalLength;
  final UniformVec3Slot _position;
  final UniformVec3Slot _forward;
  final UniformVec3Slot _right;
  final UniformVec3Slot _up;

  /// [center] is the point that the layer is drawn around.
  void set(
    FrameSnapshot frame,
    SceneResolution resolution, {
    required Vector3 center,
  }) {
    final FrameSnapshot(:camera, :screen) = frame;
    final SceneResolution(:pixelRatio, :scale, :border) = resolution;
    _pixelRatio.set(pixelRatio * scale);
    _scale.set(scale);
    _border.set(border);
    _focalLength.set(camera.focalLength);
    final targetPixel = camera.targetPixel(screen);
    final shift = resolution.placeOnGrid(frame, center)?.shift ?? Offset.zero;
    _targetPixel.set(targetPixel.x + shift.dx, targetPixel.y + shift.dy);
    _position.setVector(camera.position);
    _forward.setVector(camera.forward);
    _right.setVector(camera.right);
    _up.setVector(camera.up);
  }
}
