import 'dart:ui';

import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../../space/camera/screen_extent.dart';
import '../../../space/frame_snapshot.dart';
import '../../../space/system/body_look.dart';
import '../../pixel_art/art_pixel_grid.dart';
import '../../pixel_art/held_body_views.dart';
import '../../pixel_art/pixel_art_table.dart';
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
    BodyLook look, {
    required HoleLook holeLook,
    required Lighting lighting,
    required PlanetTextures? planetTextures,
    required HoleTextures holeTextures,
    required PixelArtTable artTable,
  }) : this._(
         program.fragmentShader(),
         look,
         holeLook,
         lighting,
         planetTextures,
         holeTextures,
         artTable,
       );

  BodyLayer._(
    this.fragmentShader,
    BodyLook look,
    HoleLook holeLook,
    Lighting lighting,
    PlanetTextures? planetTextures,
    HoleTextures holeTextures,
    PixelArtTable artTable,
  ) : _images = [...?planetTextures?.images, ...holeTextures.images],
      _camera = CameraUniforms(fragmentShader),
      _hole = HoleUniforms(fragmentShader, holeLook),
      _body = BodyUniforms(fragmentShader, look, lighting),
      _artTable = artTable.image,
      _samplers = Samplers(fragmentShader) {
    planetTextures?.setSizes(fragmentShader);
  }

  final FragmentShader fragmentShader;

  final List<Image> _images;
  final CameraUniforms _camera;
  final HoleUniforms _hole;
  final BodyUniforms _body;
  final Image _artTable;
  final Samplers _samplers;

  /// The boxes that the body in [view] is drawn in, in art pixels: its own
  /// box, and the rest of the lensing sphere's box. The body's box moves as
  /// [bodyOnGrid], and the bent rays' boxes as [bodyOnGrid] while the body is
  /// on the lensing sphere's circle, else as [bodyFollowingHole]. The boxes
  /// do not overlap, also once they move, so no pixel is drawn twice.
  ({Rect body, List<Rect> bentRays, LayerOnGrid bentRaysOnGrid}) boxesOf(
    BodyView view,
    SceneResolution resolution, {
    required LayerOnGrid bodyOnGrid,
    required LayerOnGrid bodyFollowingHole,
  }) {
    final (:frame, :pose) = view;
    final shift = bodyOnGrid.drawnToSnapped * resolution.scale;
    final body = frame
        .boxOfSphere(pose.sphere.center, pose.reach, resolution)
        .shift(shift);
    final lensing = frame
        .boxOfSphere(Vector3.zero(), lensingRadius, resolution)
        .shift(shift);
    // Move the images in the bent rays with the hole, so that they stay on it,
    // unless the body is in the lensing sphere's circle. There, the lens moves
    // parts of the body's own picture into the bent rays' boxes, and two moves
    // would tear it apart. A held body there stays within an art pixel of its
    // place to the hole.
    final isOnLens =
        (body.center - lensing.center).distance <
        (body.width + lensing.width) / 2;
    final bentRaysOnGrid = isOnLens ? bodyOnGrid : bodyFollowingHole;
    // Cut out the body twice: where the bent rays' layer has the body itself,
    // and where the body's own layer puts it after the two moves.
    final bodyOnHole = body.shift(
      (bodyOnGrid.moveAfterDrawing - bentRaysOnGrid.moveAfterDrawing) *
          resolution.scale,
    );
    return (
      body: body,
      bentRays: lensing.rectsOutside([body, bodyOnHole]),
      bentRaysOnGrid: bentRaysOnGrid,
    );
  }

  void set(
    BodyView view,
    SceneResolution resolution, {
    required Offset drawnToSnapped,
    required double holeSpinTime,
  }) {
    final (:frame, :pose) = view;
    _camera.set(frame, resolution, drawnToSnapped: drawnToSnapped);
    _hole.set(spinTime: holeSpinTime);
    _body.set(pose, frame.camera);
    _samplers.set([..._images, _artTable]);
  }

  void dispose() => fragmentShader.dispose();
}

extension on FrameSnapshot {
  /// The box that a sphere is drawn in, in art pixels. It is empty if the
  /// sphere is behind the camera, and the whole canvas if only part of the
  /// sphere is at or behind the plane through the camera.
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
