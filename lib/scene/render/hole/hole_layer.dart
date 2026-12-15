import 'dart:ui';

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
      _stars = StarLayer(textures.sky, look.jetLength, pull: look.pull),
      _isOverStars = fragmentShader.getSingleUniformFloat('uIsOverStars'),
      _coveringLight = fragmentShader.getSingleUniformFloat('uCoveringLight'),
      _faintestSolidGas = fragmentShader.getUniformFloat('uSolidGas', 0),
      _solidGasLight = fragmentShader.getUniformFloat('uSolidGas', 1),
      _pixelArt = PixelArtUniforms(fragmentShader),
      _samplers = Samplers(fragmentShader);

  /// The light of the hole's gas over its shadow, from 0 to 1 in its brightest
  /// channel, from which the gas is drawn as solid when the hole covers the
  /// sky. Fainter gas stays as it is.
  static const _faintestSolidGasLight = 0.03;

  /// The light that the faintest solid gas rises to, from 0 to 1. Brighter gas
  /// rises less, up to 1.
  static const _lowestSolidGasLight = 0.4;

  final FragmentShader fragmentShader;
  final List<Image> _images;
  final CameraUniforms _camera;
  final HoleUniforms _hole;
  final SkyUniforms _sky;
  final StarLayer _stars;
  final UniformFloatSlot _isOverStars;
  final UniformFloatSlot _coveringLight;
  final UniformFloatSlot _faintestSolidGas;
  final UniformFloatSlot _solidGasLight;
  final PixelArtUniforms _pixelArt;
  final Samplers _samplers;

  void set(
    FrameSnapshot frame,
    SceneResolution resolution, {
    required GridPlace? place,
  }) {
    _camera.set(frame, resolution, place: place);
    final coveringLight =
        resolution.pixelArt?.tables.look.skyStyle.coveringLight;
    // With a covering light, the star layer draws the jets. Their light fades
    // too slowly from their middle for a hard edge at a light to give them a
    // good shape.
    _hole.set(
      spinTime: frame.clocks.holeSpinTime,
      jetGain: coveringLight == null ? 1 : 0,
    );
    final sky = _sky.setAndBake(resolution);
    _isOverStars.set(_stars.areShownAt(resolution) ? 1 : 0);
    _coveringLight.set(coveringLight ?? 0);
    // A hole drawn over the sky has gas as solid as the rest of a drawing.
    _faintestSolidGas.set(coveringLight == null ? 0 : _faintestSolidGasLight);
    _solidGasLight.set(coveringLight == null ? 0 : _lowestSolidGasLight);
    _samplers.set([
      ..._images,
      sky,
      _pixelArt.set(resolution.pixelArt, place: place),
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
