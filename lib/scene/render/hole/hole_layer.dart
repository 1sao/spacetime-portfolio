import 'dart:ui';

import '../../../space/frame_snapshot.dart';
import '../../pixel_art/pixel_grid.dart';
import '../../pixel_art/sky_panorama.dart';
import '../../pixel_art/star_layer.dart';
import '../loading/scene_textures.dart';
import '../looks.dart';
import '../scene_resolution.dart';
import '../shader/camera_uniforms.dart';
import '../shader/checked_uniforms.dart';
import '../shader/samplers.dart';
import 'hole_uniforms.dart';

const holeLayerAsset = 'shaders/hole_layer.frag';

/// The shader of the hole and the sky, `shaders/hole_layer.frag`.
class HoleLayer {
  HoleLayer(
    FragmentProgram program,
    HoleLook look, {
    required FragmentProgram starProgram,
    required SceneTextures textures,
  }) : this._(program.fragmentShader(), look, starProgram, textures);

  HoleLayer._(
    this.fragmentShader,
    HoleLook look,
    FragmentProgram starProgram,
    SceneTextures textures,
  ) : _images = textures.hole.images,
      _camera = CameraUniforms(fragmentShader),
      _hole = HoleUniforms(fragmentShader, look),
      _sky = textures.sky.image,
      _stars = StarLayer(starProgram, look, path: textures.hole.path),
      _artTable = textures.art.scene.image,
      _panoramaUniforms = PanoramaUniforms(fragmentShader),
      _samplers = Samplers(fragmentShader) {
    fragmentShader
        .getSingleUniformFloat('uSkyCells')
        .set(textures.sky.cells.toDouble());
  }

  final FragmentShader fragmentShader;
  final List<Image> _images;
  final CameraUniforms _camera;
  final HoleUniforms _hole;
  final Image _sky;
  final StarLayer _stars;
  final Image _artTable;
  final PanoramaUniforms _panoramaUniforms;
  final Samplers _samplers;
  final _panorama = SkyPanorama();

  void set(
    FrameSnapshot frame,
    SceneResolution resolution, {
    required GridPlace? place,
  }) {
    _camera.set(frame, resolution, place: place);
    _hole.set(spinTime: frame.clocks.holeSpinTime);
    _panoramaUniforms.set(frame.camera, _panorama.turnOf(frame.camera));
    _samplers.set([..._images, _sky, _artTable]);
  }

  /// Draws what shows through this layer, in [parts] of the screen.
  void paintBehind(
    Canvas canvas,
    FrameSnapshot frame,
    SceneResolution resolution, {
    required List<Rect> parts,
  }) {
    _stars.paint(
      canvas,
      frame,
      resolution,
      parts: parts,
      panoramaTurn: _panorama.turnOf(frame.camera),
    );
  }

  void dispose() {
    _stars.dispose();
    fragmentShader.dispose();
  }
}
