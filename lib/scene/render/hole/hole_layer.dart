import 'dart:ui';

import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../../space/frame_snapshot.dart';
import '../../pixel_art/pixel_art_uniforms.dart';
import '../../pixel_art/pixel_grid.dart';
import '../../pixel_art/star_layer.dart';
import '../loading/scene_textures.dart';
import '../looks.dart';
import '../scene_resolution.dart';
import '../shader/camera_uniforms.dart';
import '../shader/checked_uniforms.dart';
import '../shader/samplers.dart';
import '../sky/sky_uniforms.dart';
import 'hole_uniforms.dart';

const holeLayerAsset = 'shaders/hole_layer.frag';

/// The shader of the hole and the sky, `shaders/hole_layer.frag`.
class HoleLayer {
  HoleLayer(
    FragmentProgram program,
    HoleLook look, {
    required SceneTextures textures,
  }) : this._(program.fragmentShader(), look, textures);

  HoleLayer._(this.fragmentShader, HoleLook look, SceneTextures textures)
    : _images = textures.hole.images,
      _camera = CameraUniforms(fragmentShader),
      _hole = HoleUniforms(fragmentShader, look),
      _sky = SkyUniforms(fragmentShader, textures.sky),
      _stars = StarLayer(textures.sky, pull: look.pull),
      _isOverStars = fragmentShader.getSingleUniformFloat('uIsOverStars'),
      _pixelArt = PixelArtUniforms(fragmentShader),
      _samplers = Samplers(fragmentShader);

  final FragmentShader fragmentShader;
  final List<Image> _images;
  final CameraUniforms _camera;
  final HoleUniforms _hole;
  final SkyUniforms _sky;
  final StarLayer _stars;
  final UniformFloatSlot _isOverStars;
  final PixelArtUniforms _pixelArt;
  final Samplers _samplers;

  void set(FrameSnapshot frame, SceneResolution resolution) {
    _camera.set(frame, resolution, center: Vector3.zero());
    _hole.set(spinTime: frame.clocks.holeSpinTime);
    final sky = _sky.setAndBake(resolution);
    _isOverStars.set(_stars.areShownAt(resolution) ? 1 : 0);
    _samplers.set([
      ..._images,
      sky,
      _pixelArt.set(
        resolution.pixelArt,
        place: resolution.placeOnGrid(frame, Vector3.zero()),
      ),
    ]);
  }

  /// Draws what shows through this layer.
  void paintBehind(
    Canvas canvas,
    FrameSnapshot frame,
    SceneResolution resolution,
  ) {
    if (_stars.areShownAt(resolution)) _stars.paint(canvas, frame, resolution);
  }

  void dispose() {
    _stars.dispose();
    fragmentShader.dispose();
  }
}
