import 'dart:math' as math;
import 'dart:ui';

import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../space/camera/camera.dart';
import '../../space/frame_snapshot.dart';
import '../../space/system/system.dart';
import '../render/hole/lensing_radius.dart';
import '../render/looks.dart';
import '../render/scene_resolution.dart';
import '../render/shader/camera_uniforms.dart';
import '../render/shader/checked_uniforms.dart';
import '../render/shader/samplers.dart';
import '../render/shader/uniform_values.dart';
import 'pixel_art.dart';
import 'pixel_grid.dart';
import 'sky_panorama.dart';
import 'sky_style.dart';

const starLayerAsset = 'shaders/star_layer.frag';

/// The shader of the stars of [StarDrawing.isShader], `shaders/star_layer.frag`.
class StarShaderLayer {
  StarShaderLayer(FragmentProgram program, HoleLook look, {required Image path})
    : this._(program.fragmentShader(), look, path);

  StarShaderLayer._(this.fragmentShader, HoleLook look, this._path)
    : _camera = CameraUniforms(fragmentShader),
      _cells = fragmentShader.getUniformVec3('uStarCells'),
      _chances = fragmentShader.getUniformVec3('uStarChances'),
      _margins = fragmentShader.getUniformVec3('uStarMargins'),
      _twinkleStep = fragmentShader.getSingleUniformFloat('uTwinkleStep'),
      _arcGains = fragmentShader.getUniformVec3('uArcGains'),
      _panorama = PanoramaUniforms(fragmentShader),
      _samplers = Samplers(fragmentShader) {
    fragmentShader
      ..getSingleUniformFloat('uHoleShadowRadius').set(holeShadowRadius)
      ..getSingleUniformFloat('uLensingRadius').set(lensingRadius)
      ..getUniformVec3('uGlowColor').setRgb(look.glowColor);
  }

  /// How many small, medium and large stars the whole sky has, at a sky focal
  /// length of 1000.
  static const _counts = [1800, 240, 45];

  /// For each size, the art pixels from a star's middle square to its
  /// farthest one, with one to spare.
  static const _reaches = [1, 3, 9];

  /// The share of the cells that have a star, if the sky has that many
  /// cells. Fewer cells leave less of a grid in the stars' places.
  static const _chance = 0.7;

  static final _shapes = StarShapes.image();

  /// The step between the directions that the layer's grid can follow, in
  /// radians.
  static const _anchorStep = 5 * math.pi / 180;

  final FragmentShader fragmentShader;

  final Image _path;
  final CameraUniforms _camera;
  final UniformVec3Slot _cells;
  final UniformVec3Slot _chances;
  final UniformVec3Slot _margins;
  final UniformFloatSlot _twinkleStep;
  final UniformVec3Slot _arcGains;
  final PanoramaUniforms _panorama;
  final Samplers _samplers;

  /// Draws the stars in [parts] of the screen. [panoramaTurn] is
  /// [SkyPanorama.turnOf] the camera, or null for stars in perspective.
  /// [twinkleStep] is null if the stars do not twinkle.
  void paint(
    Canvas canvas,
    FrameSnapshot frame,
    SceneResolution resolution, {
    required List<Rect> parts,
    required StarDrawing starDrawing,
    required Offset? panoramaTurn,
    required int? twinkleStep,
  }) {
    // Put the layer's art pixels on the sky, not on the hole, so that each
    // star keeps its pixels as the camera turns, and moves by device pixels.
    final GridPlace? place;
    if (panoramaTurn == null) {
      final anchor = _skyAnchorOf(frame.camera);
      place = resolution.placeOnGrid(
        frame,
        anchor,
        drawnFrame: frame,
        drawnCenter: anchor,
      );
    } else {
      place = resolution.placePixelOnGrid(
        SkyPanorama.originOn(frame, panoramaTurn),
      );
    }
    final move = place?.move ?? Offset.zero;
    _panorama.set(frame.camera, panoramaTurn);
    _set(
      frame,
      resolution,
      place: place,
      hasArcs: starDrawing == .shaderArcs,
      twinkleStep: twinkleStep,
    );
    resolution.drawLayer(
      canvas,
      resolution.layerParts(const [Rect.largest], parts: parts, move: move),
      fragmentShader,
      move: move,
    );
  }

  /// A far point near the middle of the view, which stays where it is in the
  /// sky until the camera turns by about [_anchorStep]. Then it jumps, and
  /// the stars with it, by less than an art pixel.
  static Vector3 _skyAnchorOf(Camera camera) {
    final forward = camera.forward;
    double snap(double angle) =>
        (angle / _anchorStep).roundToDouble() * _anchorStep;
    final pitch = snap(math.asin(forward.y.clamp(-1.0, 1.0)));
    final yaw = snap(math.atan2(forward.x, forward.z));
    return camera.position +
        Vector3(
              math.cos(pitch) * math.sin(yaw),
              math.sin(pitch),
              math.cos(pitch) * math.cos(yaw),
            ) *
            1e6;
  }

  void _set(
    FrameSnapshot frame,
    SceneResolution resolution, {
    required GridPlace? place,
    required bool hasArcs,
    required int? twinkleStep,
  }) {
    _camera.set(frame, resolution, place: place);
    // As much as StarLayer's arcs, for each time past 1 that the hole
    // stretches the sky.
    if (hasArcs) {
      _arcGains.set(1.2, 6, 9);
    } else {
      _arcGains.set(0, 0, 0);
    }
    // A shorter focal length shows more of the sky, so the sky gets fewer
    // stars, and the screen has as many as before.
    final countScale = math.pow(resolution.skyFocalLength / 1000, 2);
    // In radians, in the middle of the screen.
    final artPixelAngle = 1 / (resolution.scale * frame.camera.focalLength);
    final cells = <double>[];
    final chances = <double>[];
    final margins = <double>[];
    for (final (size, count) in _counts.indexed) {
      final stars = count * countScale;
      final across = math.max(1, math.sqrt(stars / (6 * _chance)).round());
      cells.add(across.toDouble());
      chances.add(math.min(1, stars / (6 * across * across)));
      // A radian is from 4 / pi to 1.5 times that of a face's units, by where
      // on the face and which way.
      margins.add(
        math.min(
          1.5 * _reaches[size] * artPixelAngle * 4 / math.pi,
          0.45 * 2 / across,
        ),
      );
    }
    _cells.set(cells[0], cells[1], cells[2]);
    _chances.set(chances[0], chances[1], chances[2]);
    _margins.set(margins[0], margins[1], margins[2]);
    _twinkleStep.set(twinkleStep?.toDouble() ?? -1);
    _samplers.set([_path, _shapes]);
  }

  void dispose() => fragmentShader.dispose();
}

/// The shapes of the medium and large stars of [StarStyle.sparkling], in one
/// row of tiles for `shaders/include/pixel_stars.glsl`.
///
/// Each tile is [_reach] * 2 + 1 art pixels across, with the star's middle in
/// its middle. The tiles are the medium stars with even and odd phases, then
/// the large stars that are narrow and wide, each with twinkles -1, 0, 1 and 2.
/// Red is the tone, from 0 (dim) to 3 (bright), plus 1, over 4. Black is no
/// square.
abstract final class StarShapes {
  static const _reach = 9;

  static Image image() {
    const size = 2 * _reach + 1;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    var tile = 0;
    for (final isLarge in const [false, true]) {
      for (final isOdd in const [false, true]) {
        for (var twinkle = -1; twinkle <= 2; twinkle++) {
          for (var y = -_reach; y <= _reach; y++) {
            for (var x = -_reach; x <= _reach; x++) {
              final tone = isLarge
                  ? _largeTone(x, y, twinkle, isWide: isOdd)
                  : _mediumTone(x, y, twinkle, isOdd: isOdd);
              if (tone < 0) continue;
              final value = ((tone + 1) * 255 / 4).round();
              canvas.drawRect(
                Rect.fromLTWH(
                  (tile * size + x + _reach).toDouble(),
                  (y + _reach).toDouble(),
                  1,
                  1,
                ),
                Paint()..color = Color.fromARGB(255, value, value, value),
              );
            }
          }
          tile++;
        }
      }
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(tile * size, size);
    picture.dispose();
    return image;
  }

  static bool _isOnCross(int x, int y, int arm) =>
      (y == 0 && x.abs() <= arm) || (x == 0 && y.abs() <= arm);

  static int _mediumTone(int x, int y, int twinkle, {required bool isOdd}) {
    final isMiddle = x == 0 && y == 0;
    var tone = -1;
    if (isOdd) {
      if (twinkle >= 1 && x.abs() == 2 && y.abs() == 2) tone = 1;
      if (twinkle >= 0 && x.abs() == 1 && y.abs() == 1) tone = 2;
      if (isMiddle) tone = 3;
    } else {
      if (twinkle >= 2 && _isOnCross(x, y, 2)) tone = 0;
      if (twinkle >= 0 && _isOnCross(x, y, 1)) tone = twinkle >= 1 ? 2 : 1;
      if (isMiddle) tone = twinkle < 0 ? 2 : 3;
    }
    return tone;
  }

  /// A long cross with a dot past the end of each arm.
  static int _largeTone(int x, int y, int twinkle, {required bool isWide}) {
    final arm = (isWide ? 4 : 3) + twinkle;
    final reach = math.max(x.abs(), y.abs());
    var tone = -1;
    if (isWide && reach <= 1) tone = 1;
    if (_isOnCross(x, y, arm)) tone = 1;
    if (_isOnCross(x, y, arm + 2) && reach == arm + 2) tone = 0;
    if (_isOnCross(x, y, 1)) tone = 2;
    if (x == 0 && y == 0) tone = 3;
    return tone;
  }
}
