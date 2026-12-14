import 'dart:math' as math;
import 'dart:ui';

import '../../pixel_art/pixel_art.dart';
import '../scene_resolution.dart';
import '../shader/checked_uniforms.dart';
import 'sky_cache.dart';

/// The uniform of `shaders/include/sky.glsl`, and the baked sky that it goes
/// with.
class SkyUniforms {
  /// Drawn stars are one cell wide, so their cells are nearly as small as a
  /// pixel. Larger ones make some stars twice as wide as others.
  static const _starCellShare = 1.3;

  SkyUniforms(FragmentShader shader, this._cache)
    : _cells = shader.getSingleUniformFloat('uSkyCells');

  final SkyCache _cache;
  final UniformFloatSlot _cells;

  /// Sets the uniform, and returns the sky that is baked for it.
  ///
  /// The lattice is the sharp scene's, so the sky stays the same when the scene
  /// turns soft.
  Image setAndBake(SceneResolution resolution) {
    final cells = _calculateSkyCells(
      resolution.skyFocalLength,
      resolution.skyPixelRatio,
    );
    if (resolution.hasEffect(PixelArtEffect.stars)) {
      final starCells = _calculateSkyCells(
        resolution.skyFocalLength,
        resolution.skyPixelRatio * _starCellShare,
      );
      if (_cache.pixelSky.imageFor(starCells) case final image?) {
        _cells.set(starCells);
        return image;
      }
    }
    _cells.set(cells);
    return _cache.imageFor(cells);
  }
}

/// The number of cells across each face of the sky's lattice
/// (`latticePlace` in `shaders/include/sky.glsl`) for [focalLength] and
/// [pixelRatio], so that every cell gets at least one device pixel.
///
/// A face spans π/2 rad, so each of its N cells spans π/(2N) rad. Take f as
/// [focalLength] and r as the pixel ratio. At the middle of the screen, a
/// device pixel spans 1/(f · r) rad, because f is in logical pixels per unit
/// of slope. So with N = π/2 · f · r, a cell is one pixel wide there. With a
/// longer focal length, a cell is wider than that.
///
/// But a cell can be narrower than that: near an edge of the cube, a cell
/// is cos(π/4) ≈ 0.71 as wide along the edge. And when the view is turned
/// against the cube, the pixel grid is turned against the cells. A cell
/// narrower than a pixel can get no pixel, and then its stars blink.
/// [_skyCellsPerPixel] makes the cells wider than a pixel.
///
/// N is a multiple of 32. Because N is even, the edge of the face at π/4
/// is a cell edge, so there are no narrow cells along the cube's edges.
/// The steps of 32 also keep the lattice the same through small changes
/// of the screen size.
///
/// On a very large screen, N stops at [_maxSkyCells], and the cells are
/// wider than a pixel.
double _calculateSkyCells(double focalLength, double pixelRatio) {
  final cells = _skyCellsPerPixel * math.pi / 2 * focalLength * pixelRatio;
  return (math.max(1, (cells / 32).round()) * 32.0).clamp(32, _maxSkyCells);
}

/// The most cells across a face of the sky's lattice: the baked sky is 3
/// faces wide, and 3 · 1344 is the largest multiple of 32 that stays within
/// 4096 pixels, the widest image that almost every GPU on the web can hold.
const _maxSkyCells = 1344.0;

/// The sky's lattice cells per device pixel at the middle of the screen.
///
/// Chosen with a simulation of the lattice at 1280x800 at a pixel ratio of
/// 2, over 15 views from straight ahead to near straight down: with 1, about
/// 14 % of the cells get no pixel; with 0.7, up to 4 %; with 0.65, none. A
/// smaller number makes the stars more blocky.
const _skyCellsPerPixel = 0.65;
