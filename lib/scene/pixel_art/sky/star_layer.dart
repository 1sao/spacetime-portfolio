import 'dart:math' as math;
import 'dart:ui';

import '../../../space/frame_snapshot.dart';
import '../../../space/system/system.dart';
import '../../render/hole/lensing_radius.dart';
import '../../render/looks.dart';
import '../../render/shader/camera_uniforms.dart';
import '../../render/shader/checked_uniforms.dart';
import '../../render/shader/panorama_uniforms.dart';
import '../../render/shader/samplers.dart';
import '../../render/shader/uniform_values.dart';
import '../art_pixel_grid.dart';
import 'sky_panorama.dart';
import 'star_shapes.dart';

const starLayerAsset = 'shaders/star_layer.frag';

/// The stars, behind the hole's layer, at random places on a [SkyPanorama].
class StarLayer {
  StarLayer(FragmentProgram program, HoleLook look, {required Image path})
    : this._(program.fragmentShader(), look, path);

  StarLayer._(this.fragmentShader, HoleLook look, this._holePath)
    : _camera = CameraUniforms(fragmentShader),
      _cells = fragmentShader.getUniformVec3('uStarCells'),
      _chances = fragmentShader.getUniformVec3('uStarChances'),
      _margins = fragmentShader.getUniformVec3('uStarMargins'),
      _twinkleStep = fragmentShader.getSingleUniformFloat('uTwinkleStep'),
      _panorama = PanoramaUniforms(fragmentShader),
      _samplers = Samplers(fragmentShader) {
    fragmentShader
      ..getSingleUniformFloat('uHoleShadowRadius').set(holeShadowRadius)
      ..getSingleUniformFloat('uLensingRadius').set(lensingRadius)
      ..getUniformVec3('uGlowColor').setRgb(look.glowColor);
  }

  /// For each size, from small to large: how many stars the whole sky has at
  /// a sky focal length of [_countsFocalLength], and the art pixels from a
  /// star's middle square to its farthest one, with one to spare.
  static const _sizes = [
    (count: 1800, reach: 1),
    (count: 240, reach: 3),
    (count: 45, reach: 9),
  ];

  static const _countsFocalLength = 1000.0;

  /// The share of a grid's cells that have a star. Below 1, the empty cells
  /// break up the grid's rows, so that the stars do not line up.
  static const _chance = 0.7;

  static final _shapes = StarShapes.image();

  final FragmentShader fragmentShader;

  final Image _holePath;
  final CameraUniforms _camera;
  final UniformVec3Slot _cells;
  final UniformVec3Slot _chances;
  final UniformVec3Slot _margins;
  final UniformFloatSlot _twinkleStep;
  final PanoramaUniforms _panorama;
  final Samplers _samplers;

  /// Draws the stars in [parts] of the screen, given in art pixels.
  void paint(
    Canvas canvas,
    FrameSnapshot frame,
    ArtPixelGrid grid, {
    required List<Rect> parts,
  }) {
    // Start from black, the sky between the stars.
    canvas.drawColor(const Color(0xFF000000), .src);
    // Put the layer's art pixels on the panorama, so that each star keeps its
    // pixels as the camera turns, and moves by device pixels.
    final starsOnGrid = grid.snap(SkyPanorama.originOn(frame));
    _panorama.set(frame);
    _set(frame, grid, drawnToSnapped: starsOnGrid.drawnToSnapped);
    starsOnGrid.draw(
      canvas,
      starsOnGrid.partsToDraw(const [Rect.largest], shownIn: parts),
      fragmentShader,
    );
  }

  void _set(
    FrameSnapshot frame,
    ArtPixelGrid grid, {
    required Offset drawnToSnapped,
  }) {
    _camera.set(frame, grid, drawnToSnapped: drawnToSnapped);
    final countScale = frame.starCountScale;
    final artPixelAngle = 1 / (grid.scale * frame.camera.focalLength);
    final starGrids = [
      for (final size in _sizes)
        _starGrid(
          stars: size.count * countScale,
          reach: size.reach,
          artPixelAngle: artPixelAngle,
        ),
    ];
    final [small, medium, large] = starGrids;
    _cells.set(small.cells, medium.cells, large.cells);
    _chances.set(small.chance, medium.chance, large.chance);
    _margins.set(small.margin, medium.margin, large.margin);
    _twinkleStep.set(frame.twinkleStep.toDouble());
    _samplers.set([_holePath, _shapes]);
  }

  /// The grid on each face of the cube around the camera that has [stars] in
  /// all, at most one in each cell. Its margin is an angle across or along a
  /// face, in radians. [artPixelAngle] is an art pixel's angle in the middle
  /// of the screen.
  static ({double cells, double chance, double margin}) _starGrid({
    required double stars,
    required int reach,
    required double artPixelAngle,
  }) {
    final across = math.max(1, math.sqrt(stars / (6 * _chance)).round());
    return (
      cells: across.toDouble(),
      chance: math.min(1.0, stars / (6 * across * across)),
      // One radian of sky spans from 1 to about 1.5 radians of a face's
      // angles, by where it is on the face. Take the most, so that no star
      // reaches past its cell's edge.
      margin: math.min(
        1.5 * reach * artPixelAngle,
        0.45 * (math.pi / 2) / across,
      ),
    );
  }

  void dispose() => fragmentShader.dispose();
}

extension on FrameSnapshot {
  /// How many stars the sky has, as a share of the counts in
  /// [StarLayer._sizes]. A shorter focal length shows more of the sky, so the
  /// sky gets fewer stars, and the screen has as many as before.
  double get starCountScale => math
      .pow(config.skyFocalLength / StarLayer._countsFocalLength, 2)
      .toDouble();
}
