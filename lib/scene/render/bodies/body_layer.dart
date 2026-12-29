import 'dart:ui';

import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../../space/camera/camera.dart';
import '../../../space/camera/screen_extent.dart';
import '../../../space/frame_snapshot.dart';
import '../../../space/system/body.dart';
import '../../../space/system/body_look.dart';
import '../../pixel_art/art_pixel_grid.dart';
import '../../pixel_art/pixel_art_table.dart';
import '../../pixel_art/surface_cells.dart';
import '../hole/hole_textures.dart';
import '../hole/hole_uniforms.dart';
import '../hole/lensing_radius.dart';
import '../looks.dart';
import '../rects_outside.dart';
import '../shader/camera_uniforms.dart';
import '../shader/checked_uniforms.dart';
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
      _samplers = Samplers(fragmentShader),
      _surfaceCells = look is KeplerLook
          ? fragmentShader.getSingleUniformFloat('uSurfaceCells')
          : null {
    planetTextures?.setSizes(fragmentShader);
  }

  final FragmentShader fragmentShader;

  final List<Image> _images;
  final CameraUniforms _camera;
  final HoleUniforms _hole;
  final BodyUniforms _body;
  final Image _artTable;
  final Samplers _samplers;

  /// `uSurfaceCells`, for a Kepler planet.
  final UniformFloatSlot? _surfaceCells;

  /// The parts of the screen to draw [pose] in, in art pixels: the box around
  /// the body, and the area where the hole bends light, which can show the body
  /// a second time.
  List<Rect> boxesOf(
    FrameSnapshot frame,
    BodyPose pose,
    ArtPixelGrid grid, {
    required LayerOnGrid bodyOnGrid,
  }) {
    final shift = bodyOnGrid.drawnToSnapped * grid.scale;
    final body = frame
        .boxOfSphere(pose.sphere.center, pose.reach, grid)
        .shift(shift);
    // Bent light shows only what is behind the hole.
    if (pose.isInFrontOfHole(frame.camera)) return [body];
    final lensing = frame
        .boxOfSphere(Vector3.zero(), lensingRadius, grid)
        .shift(shift);
    return [
      body,
      ...lensing.rectsOutside([body]),
    ];
  }

  void set(
    FrameSnapshot frame,
    BodyPose pose,
    ArtPixelGrid grid, {
    required Offset drawnToSnapped,
    required double holeSpinTime,
  }) {
    _camera.set(frame, grid, drawnToSnapped: drawnToSnapped);
    _hole.set(spinTime: holeSpinTime);
    _body.set(pose, frame.camera);
    _surfaceCells?.set(_cellsOf(pose, frame.camera, grid));
    _samplers.set([..._images, _artTable]);
  }

  void dispose() => fragmentShader.dispose();
}

/// The cells around the equator of [pose], or 0 if the body is not fully in
/// front of [camera].
double _cellsOf(BodyPose pose, Camera camera, ArtPixelGrid grid) {
  final depth = (pose.sphere.center - camera.position).dot(camera.forward);
  if (depth <= pose.reach) return 0;
  return surfaceCellsAround(
    pose.sphere.radius * camera.focalLength * grid.scale / depth,
  );
}

extension on BodyPose {
  /// Whether the whole body is on the camera's side of the hole.
  bool isInFrontOfHole(Camera camera) =>
      sphere.center.dot(camera.position.normalized()) >= reach;
}

extension on FrameSnapshot {
  /// The box that a sphere is drawn in, in art pixels. It is empty if the
  /// sphere is behind the camera, and the whole canvas if only part of the
  /// sphere is at or behind the plane through the camera.
  Rect boxOfSphere(Vector3 center, double radius, ArtPixelGrid grid) {
    final depth = (center - camera.position).dot(camera.forward);
    if (depth <= -radius) return Rect.zero;
    final pixel = camera.project(center, screen);
    final pixelRadius = camera.boundingRadius(center, radius);
    if (pixel == null || pixelRadius == null) return Rect.largest;
    return grid.toArtPixels(
      Rect.fromCircle(center: Offset(pixel.x, pixel.y), radius: pixelRadius),
    );
  }
}
