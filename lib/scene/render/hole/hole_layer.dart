import 'dart:ui';

import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../../space/frame_snapshot.dart';
import '../../pixel_art/pixel_art.dart';
import '../../pixel_art/pixel_art_uniforms.dart';
import '../../pixel_art/pixel_grid.dart';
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
      _pixelArt = PixelArtUniforms(fragmentShader),
      _samplers = Samplers(fragmentShader);

  final FragmentShader fragmentShader;
  final List<Image> _images;
  final CameraUniforms _camera;
  final HoleUniforms _hole;
  final SkyUniforms _sky;
  final PixelArtUniforms _pixelArt;
  final Samplers _samplers;

  void set(FrameSnapshot frame, SceneResolution resolution) {
    _camera.set(frame, resolution, center: Vector3.zero());
    _hole.set(spinTime: frame.clocks.holeSpinTime);
    final sky = _sky.setAndBake(resolution);
    _samplers.set([
      ..._images,
      sky,
      _pixelArt.set(
        resolution.pixelArt,
        place: resolution.placeOnGrid(frame, Vector3.zero()),
      ),
    ], unfiltered: resolution.hasEffect(PixelArtEffect.stars) ? sky : null);
  }

  void dispose() => fragmentShader.dispose();
}
