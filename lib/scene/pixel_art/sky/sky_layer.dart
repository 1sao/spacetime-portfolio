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
import '../layer_grower.dart';
import 'sky_panorama.dart';
import 'sky_textures.dart';
import 'star_shapes.dart';

const skyLayerAsset = 'shaders/sky_layer.frag';

/// The sky behind the hole's layer: the nebula from [SkyTextures], and stars
/// at random places on a [SkyPanorama].
class SkyLayer {
  SkyLayer(
    FragmentProgram program,
    HoleLook look, {
    required Image path,
    required SkyTextures sky,
    required LayerGrower grower,
  }) : this._(program.fragmentShader(), look, path, sky, grower);

  SkyLayer._(
    this.fragmentShader,
    HoleLook look,
    this._holePath,
    this._sky,
    this._grower,
  ) : _camera = CameraUniforms(fragmentShader),
      _cells = fragmentShader.getUniformVec3('uStarCells'),
      _emptyChances = fragmentShader.getUniformVec3('uStarEmptyChances'),
      _denseChances = fragmentShader.getUniformVec3('uStarDenseChances'),
      _margins = fragmentShader.getUniformVec3('uStarMargins'),
      _twinkleStep = fragmentShader.getSingleUniformFloat('uTwinkleStep'),
      _panorama = PanoramaUniforms(fragmentShader),
      _samplers = Samplers(fragmentShader) {
    fragmentShader
      ..getSingleUniformFloat('uHoleShadowRadius').set(holeShadowRadius)
      ..getSingleUniformFloat('uLensingRadius').set(lensingRadius)
      ..getUniformVec3('uGlowColor').setRgb(look.glowColor)
      ..getSingleUniformFloat('uSkyCells').set(_sky.cells.toDouble())
      ..getSingleUniformFloat('uSkySeed').set(_sky.seed.toDouble());
  }

  /// For each size, from small to large: about how many stars the whole sky
  /// would have at a sky focal length of [_countsFocalLength] if it were all
  /// empty sky, and if it were all thick clouds, and the art pixels from a
  /// star's middle square to its farthest one, with one to spare. A cell's
  /// chance of a star moves between the two with the nebula's density at the
  /// star, so the sky's count follows its clouds.
  static const _sizes = [
    (emptySkyStars: 1400, denseCloudStars: 5600, reach: 1),
    (emptySkyStars: 100, denseCloudStars: 1010, reach: 3),
    (emptySkyStars: 12, denseCloudStars: 580, reach: 9),
  ];

  static const _countsFocalLength = 1000.0;

  /// The share of a grid's cells that have a star in thick clouds, at most.
  /// Below 1, the empty cells break up the grid's rows, so that the stars do
  /// not line up.
  static const _densestChance = 0.8;

  static final _shapes = StarShapes.image();

  final FragmentShader fragmentShader;

  final Image _holePath;
  final SkyTextures _sky;
  final LayerGrower _grower;
  final CameraUniforms _camera;
  final UniformVec3Slot _cells;
  final UniformVec3Slot _emptyChances;
  final UniformVec3Slot _denseChances;
  final UniformVec3Slot _margins;
  final UniformFloatSlot _twinkleStep;
  final PanoramaUniforms _panorama;
  final Samplers _samplers;

  /// Draws the sky in [parts] of the screen, given in art pixels.
  void paint(
    Canvas canvas,
    FrameSnapshot frame,
    ArtPixelGrid grid, {
    required List<Rect> parts,
  }) {
    // Start from black, for the screen's edges that the layer's grid does not
    // reach.
    canvas.drawColor(const Color(0xFF000000), .src);
    // Snap the layer to the panorama's origin, so that each star and the nebula
    // keep their art pixels as the camera turns.
    final skyOnGrid = grid.snap(SkyPanorama.originOn(frame));
    _panorama.set(frame);
    _set(frame, grid, drawnToSnapped: skyOnGrid.drawnToSnapped);
    _grower.draw(
      canvas,
      skyOnGrid,
      skyOnGrid.partsToDraw(const [Rect.largest], shownIn: parts),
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
    // Take the sky's focal length, not the camera's. Without this, the stars
    // move in their cells as the camera zooms.
    final artPixelAngle = 1 / (grid.scale * frame.config.skyFocalLength);
    final starGrids = [
      for (final size in _sizes)
        _starGrid(
          emptySkyStars: size.emptySkyStars * countScale,
          denseCloudStars: size.denseCloudStars * countScale,
          reach: size.reach,
          artPixelAngle: artPixelAngle,
        ),
    ];
    final [small, medium, large] = starGrids;
    _cells.set(small.cells, medium.cells, large.cells);
    _emptyChances.set(small.emptyChance, medium.emptyChance, large.emptyChance);
    _denseChances.set(small.denseChance, medium.denseChance, large.denseChance);
    _margins.set(small.margin, medium.margin, large.margin);
    _twinkleStep.set(frame.twinkleStep.toDouble());
    _samplers.set([_holePath, _sky.image, _sky.ramps, _shapes]);
  }

  /// The grid on each face of the cube around the camera, at most one star
  /// in each cell. A cell's chance of a star is the one that gives about
  /// [emptySkyStars] over a sky of empty sky, and [denseCloudStars] over a
  /// sky of thick clouds. The grid's margin is an angle across or along a
  /// face, in radians. [artPixelAngle] is the angle that an art pixel would
  /// cover in the middle of the screen if the camera had the sky's focal
  /// length.
  static ({double cells, double emptyChance, double denseChance, double margin})
  _starGrid({
    required double emptySkyStars,
    required double denseCloudStars,
    required int reach,
    required double artPixelAngle,
  }) {
    // Give the thick clouds enough cells for their stars. Round up, so that
    // no more than _densestChance of their cells have a star.
    final across = math.max(
      1,
      math
          .sqrt(math.max(emptySkyStars, denseCloudStars) / (6 * _densestChance))
          .ceil(),
    );
    final allCells = 6 * across * across;
    return (
      cells: across.toDouble(),
      emptyChance: emptySkyStars / allCells,
      denseChance: denseCloudStars / allCells,
      // One radian of sky spans from 1 to about 1.5 radians of a face's
      // angles, by where it is on the face. Take the most, so that no star
      // reaches past its cell's edge, or past the face's edge for the large
      // stars, which keep the margin only from their cell's sides. This holds
      // while the camera's focal length is not much shorter than the sky's.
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
  /// [SkyLayer._sizes]. A shorter focal length shows more of the sky, so the
  /// sky gets fewer stars. Without this, the stars would crowd in small
  /// windows.
  double get starCountScale => math
      .pow(config.skyFocalLength / SkyLayer._countsFocalLength, 2)
      .toDouble();
}
