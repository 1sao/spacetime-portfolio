import 'dart:ui';

import '../../../space/frame_snapshot.dart';
import '../../pixel_art/art_pixel_grid.dart';
import '../../pixel_art/layer_grower.dart';
import '../../pixel_art/sky/sky_layer.dart';
import '../loading/scene_textures.dart';
import '../looks.dart';
import '../shader/camera_uniforms.dart';
import '../shader/samplers.dart';
import 'hole_uniforms.dart';

const holeLayerAsset = 'shaders/hole_layer.frag';

/// The shader of the hole, `shaders/hole_layer.frag`, over the sky's layer.
class HoleLayer {
  HoleLayer(
    FragmentProgram program,
    HoleLook look, {
    required FragmentProgram skyLayerProgram,
    required SceneTextures textures,
    required LayerGrower grower,
  }) : this._(
         program.fragmentShader(),
         look,
         skyLayerProgram,
         textures,
         grower,
       );

  HoleLayer._(
    this.fragmentShader,
    HoleLook look,
    FragmentProgram skyLayerProgram,
    SceneTextures textures,
    LayerGrower grower,
  ) : _images = textures.hole.images,
      _camera = CameraUniforms(fragmentShader),
      _hole = HoleUniforms(fragmentShader, look),
      _skyLayer = SkyLayer(
        skyLayerProgram,
        look,
        path: textures.hole.path,
        sky: textures.sky,
        grower: grower,
      ),
      _artTable = textures.art.holeLayer.image,
      _samplers = Samplers(fragmentShader);

  final FragmentShader fragmentShader;
  final List<Image> _images;
  final CameraUniforms _camera;
  final HoleUniforms _hole;
  final SkyLayer _skyLayer;
  final Image _artTable;
  final Samplers _samplers;

  void set(
    FrameSnapshot frame,
    ArtPixelGrid grid, {
    required Offset drawnToSnapped,
  }) {
    _camera.set(frame, grid, drawnToSnapped: drawnToSnapped);
    _hole.set(spinTime: frame.clocks.holeSpinTime);
    _samplers.set([..._images, _artTable]);
  }

  /// Draws what shows through this layer, in [parts] of the screen.
  void paintBehind(
    Canvas canvas,
    FrameSnapshot frame,
    ArtPixelGrid grid, {
    required List<Rect> parts,
  }) {
    _skyLayer.paint(canvas, frame, grid, parts: parts);
  }

  void dispose() {
    _skyLayer.dispose();
    fragmentShader.dispose();
  }
}
