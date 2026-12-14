import 'dart:ui';

import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../../space/camera/screen_extent.dart';
import '../../../space/frame_snapshot.dart';
import '../../../space/system/body.dart';
import '../../../space/system/body_look.dart';
import '../../pixel_art/pixel_art_uniforms.dart';
import '../../pixel_art/pixel_grid.dart';
import '../../pixel_art/plain_shapes.dart';
import '../hole/hole_textures.dart';
import '../hole/hole_uniforms.dart';
import '../hole/lensing_radius.dart';
import '../looks.dart';
import '../rects_outside.dart';
import '../scene_resolution.dart';
import '../shader/camera_uniforms.dart';
import '../shader/samplers.dart';
import 'body_uniforms.dart';
import 'planet_textures.dart';

const keplerLayerAsset = 'shaders/kepler_layer.frag';
const ringedLayerAsset = 'shaders/ringed_layer.frag';
const flatLayerAsset = 'shaders/flat_layer.frag';

/// The shader of one body, `shaders/kepler_layer.frag`, `ringed_layer.frag` or
/// `flat_layer.frag`.
class BodyLayer {
  BodyLayer(
    FragmentProgram program,
    BodyLook look,
    Looks looks, {
    required PlanetTextures? planetTextures,
    required HoleTextures holeTextures,
    required bool hasPlainShapes,
  }) : this._(
         program.fragmentShader(),
         look,
         looks,
         planetTextures,
         holeTextures,
         hasPlainShapes,
       );

  BodyLayer._(
    this.fragmentShader,
    this._look,
    Looks looks,
    PlanetTextures? planetTextures,
    HoleTextures holeTextures,
    bool hasPlainShapes,
  ) : _images = [...?planetTextures?.images, ...holeTextures.images],
      _camera = CameraUniforms(fragmentShader),
      _hole = HoleUniforms(fragmentShader, looks.hole),
      _body = BodyUniforms(
        fragmentShader,
        hasPlainShapes ? _look.plain : _look,
        hasPlainShapes ? looks.lighting.plain : looks.lighting,
      ),
      _pixelArt = PixelArtUniforms(fragmentShader),
      _samplers = Samplers(fragmentShader) {
    planetTextures?.setSizes(fragmentShader);
  }

  final FragmentShader fragmentShader;
  final BodyLook _look;
  final List<Image> _images;
  final CameraUniforms _camera;
  final HoleUniforms _hole;
  final BodyUniforms _body;
  final PixelArtUniforms _pixelArt;
  final Samplers _samplers;

  /// The boxes that the body in [pose] is drawn in, in the drawn scene's
  /// logical pixels: its own box, and the rest of the lensing sphere's box,
  /// where the bent rays can show it. The boxes do not overlap, so no pixel
  /// is drawn twice.
  List<Rect> boxesOf(
    BodyPose pose,
    FrameSnapshot frame,
    SceneResolution resolution,
  ) {
    final bodyBox = frame.boxOfSphere(
      pose.sphere.center,
      pose.reach,
      resolution,
    );
    final lensingBox = frame.boxOfSphere(
      Vector3.zero(),
      lensingRadius,
      resolution,
    );
    return [
      bodyBox,
      ...lensingBox.rectsOutside([bodyBox]),
    ];
  }

  void set(BodyPose pose, FrameSnapshot frame, SceneResolution resolution) {
    _camera.set(frame, resolution, center: pose.sphere.center);
    _hole.set(spinTime: frame.clocks.holeSpinTime);
    _body.set(pose, frame.camera);
    _samplers.set([
      ..._images,
      _pixelArt.set(
        resolution.pixelArt,
        place: resolution.placeOnGrid(frame, pose.sphere.center),
        body: _look,
      ),
    ]);
  }

  void dispose() => fragmentShader.dispose();
}

extension on FrameSnapshot {
  /// The box that a sphere is drawn in, in the drawn scene's logical pixels. It
  /// is empty if the sphere is behind the camera, and the whole canvas if only
  /// part of the sphere is at or behind the plane through the camera.
  Rect boxOfSphere(Vector3 center, double radius, SceneResolution resolution) {
    final depth = (center - camera.position).dot(camera.forward);
    if (depth <= -radius) return Rect.zero;
    final pixel = camera.project(center, screen);
    final pixelRadius = camera.boundingRadius(center, radius);
    if (pixel == null || pixelRadius == null) return Rect.largest;
    return resolution.toDrawn(
      Rect.fromCircle(center: Offset(pixel.x, pixel.y), radius: pixelRadius),
    );
  }
}
