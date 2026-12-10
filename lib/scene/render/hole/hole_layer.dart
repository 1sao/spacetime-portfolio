import 'dart:ui';

import '../../../space/frame_snapshot.dart';
import '../loading/scene_textures.dart';
import '../looks.dart';
import '../scene_resolution.dart';
import '../shader/camera_uniforms.dart';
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
      _samplers = Samplers(fragmentShader);

  final FragmentShader fragmentShader;
  final List<Image> _images;
  final CameraUniforms _camera;
  final HoleUniforms _hole;
  final SkyUniforms _sky;
  final Samplers _samplers;

  void set(FrameSnapshot frame, SceneResolution resolution) {
    _camera.set(frame, resolution);
    _hole.set(spinTime: frame.clocks.holeSpinTime);
    _samplers.set([..._images, _sky.setAndBake(resolution)]);
  }

  void dispose() => fragmentShader.dispose();
}
