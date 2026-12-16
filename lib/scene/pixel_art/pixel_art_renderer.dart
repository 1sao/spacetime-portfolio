import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Matrix4;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/frame_snapshot.dart';
import '../../space/scene_softness.dart';
import '../render/rects_outside.dart';
import '../render/scene_renderer.dart';
import '../render/scene_resolution.dart';
import '../render/shader/checked_uniforms.dart';
import 'animation_steps.dart';
import 'held_body_views.dart';
import 'pixel_art.dart';
import 'pixel_art_table.dart';
import 'pixel_art_uniforms.dart';
import 'pixel_grid.dart';

final pixelArtRendererProvider = FutureProvider<PixelArtRenderer>((ref) async {
  final (program, scale2x) = await (
    FragmentProgram.fromAsset('shaders/pixel_art.frag'),
    FragmentProgram.fromAsset('shaders/scale2x.frag'),
  ).wait;
  final renderer = PixelArtRenderer(
    program.fragmentShader(),
    scale2x.fragmentShader(),
  );
  ref.onDispose(renderer.dispose);
  return renderer;
});

/// Draws the scene small into an image, then the image through
/// `shaders/pixel_art.frag`.
///
/// Flutter has no shader image filters on the web, so a layer cannot do this.
class PixelArtRenderer {
  PixelArtRenderer(this._shader, this._scale2x)
    : _uniforms = PixelArtUniforms(_shader);

  static const _minPixelSize = 3.0;

  /// The art pixels around the screen that the sharpening reads.
  static const _border = 1;

  final FragmentShader _shader;
  final FragmentShader _scale2x;
  final PixelArtUniforms _uniforms;

  final _steps = AnimationSteps();
  final _heldBodyViews = HeldBodyViews();

  Image? _image;
  _ImageKey? _imageKey;

  void paint(
    Canvas canvas,
    Size size,
    FrameSnapshot frame,
    PixelArt pixelArt,
    PixelArtTables? tables,
    SceneRenderer sceneRenderer, {
    required double pixelRatio,
    required double skyFocalLength,
    required List<Rect> hiddenRects,
    required bool isHeldForReading,
  }) {
    final PixelArt(:samples) = pixelArt;
    if (pixelArt.effects.contains(PixelArtEffect.stepping)) {
      frame = _steps.of(
        frame,
        stepsPerSecond: pixelArt.animationStepsPerSecond,
      );
    }
    // On a phone, the planets are small, so they need smaller pixels.
    final wantedPixelSize = math.max(
      math.min(pixelArt.pixelSize, _minPixelSize),
      pixelArt.pixelSize * math.min(size.shortestSide / 720, 1),
    );
    // Whole device pixels, or the art pixels differ in size.
    final basePixelSize =
        (wantedPixelSize * pixelRatio).round().clamp(1, 1000) / pixelRatio;
    final isEverywhere = pixelArt.place == PixelArtPlace.everywhere;
    // Where the scene would turn soft, the pixels grow.
    final enlargement = 1 / frame.softness.scale;
    final strength = isEverywhere
        ? 1.0
        : ((enlargement - 1) / (1 / SceneSoftness.soft.scale - 1)).clamp(
            0.0,
            1.0,
          );
    final growth = pixelArt.hasDissolve ? 1 : math.min(enlargement.round(), 4);
    final pixelSize = isEverywhere
        ? basePixelSize * growth
        : math.max(
            math.min(2.0, basePixelSize),
            (basePixelSize * strength * pixelRatio).round() / pixelRatio,
          );
    // With all colors, the table would only make them coarser.
    final applied = tables == null || pixelArt.colors is AllColors
        ? null
        : (
            tables: tables,
            heldBodyViews: _heldBodyViews,
            effects: pixelArt.effects,
            nebulaBrightness: pixelArt.nebulaBrightness,
            twinklesPerSecond: isHeldForReading
                ? pixelArt.readingTwinklesPerSecond
                : pixelArt.twinklesPerSecond,
            starDrawing: pixelArt.starDrawing,
            skyProjection: pixelArt.skyProjection,
            strength: strength,
          );
    if (pixelArt.method == PixelArtMethod.layers) {
      final isGliding =
          pixelArt.effects.contains(PixelArtEffect.gliding) &&
          pixelArt.upscaling != Upscaling.scale2x;
      _paintInLayers(
        canvas,
        size,
        frame,
        sceneRenderer,
        SceneResolution(
          pixelRatio: 1,
          skyFocalLength: skyFocalLength,
          skyPixelRatio: isEverywhere ? 1 / basePixelSize : pixelRatio,
          scale: 1 / pixelSize,
          border: 0,
          pixelArt: applied,
          enlargement: isGliding
              ? LayerEnlargement(
                  pixelRatio: pixelRatio,
                  factor: pixelSize * pixelRatio,
                  filterQuality: pixelArt.upscaling.filterQuality,
                )
              : null,
        ),
        pixelRatio: pixelRatio,
        hiddenRects: hiddenRects,
        upscaling: pixelArt.upscaling,
      );
      return;
    }
    final resolution = SceneResolution(
      pixelRatio: 1,
      skyFocalLength: skyFocalLength,
      // Elsewhere, the sharp scene uses the sky too, and a change of lattice
      // bakes it again.
      skyPixelRatio: isEverywhere ? 1 / basePixelSize : pixelRatio,
      scale: samples / pixelSize,
      border: (_border * samples).toDouble(),
    );
    final width = ((size.width / pixelSize).ceil() + 2 * _border) * samples;
    final height = ((size.height / pixelSize).ceil() + 2 * _border) * samples;
    final parts = (Offset.zero & Size(width.toDouble(), height.toDouble()))
        .rectsOutside([
          for (final rect in hiddenRects)
            resolution.toDrawn(rect).deflate(resolution.border),
        ]);

    final key = _ImageKey(
      step: (frame.elapsedSeconds * pixelArt.framesPerSecond).floor(),
      width: width,
      height: height,
      parts: parts,
    );
    if (_image == null || pixelArt.framesPerSecond >= 60 || key != _imageKey) {
      final recorder = PictureRecorder();
      sceneRenderer.paint(Canvas(recorder), frame, resolution, parts: parts);
      final picture = recorder.endRecording();
      _image?.dispose();
      _image = picture.toImageSync(width, height);
      _imageKey = key;
      picture.dispose();
    }

    _shader.setImageSampler(0, _image!, filterQuality: FilterQuality.low);
    _shader
        .getUniformVec2('uSceneSize')
        .set(width.toDouble(), height.toDouble());
    void set(String name, double value) =>
        _shader.getSingleUniformFloat(name).set(value);
    set('uSamples', samples.toDouble());
    set('uBorder', _border.toDouble());
    set('uSharpness', pixelArt.sharpness);
    _shader.setImageSampler(1, _uniforms.set(applied, place: null));
    // Runs the shader once for each art pixel (and not for each pixel of the
    // screen, which costs more than the scene), then scales the layer up.
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..saveLayer(
        null,
        Paint()
          ..imageFilter = ImageFilter.matrix(
            Matrix4.diagonal3Values(pixelSize, pixelSize, 1).storage,
            filterQuality: FilterQuality.none,
          ),
      )
      ..drawParts(
        (Offset.zero &
                Size(
                  (size.width / pixelSize).ceilToDouble(),
                  (size.height / pixelSize).ceilToDouble(),
                ))
            .rectsOutside([
              for (final rect in hiddenRects)
                (rect.topLeft / pixelSize & rect.size / pixelSize).deflate(1),
            ]),
        _shader,
      )
      ..restore()
      ..restore();
  }

  void _paintInLayers(
    Canvas canvas,
    Size size,
    FrameSnapshot frame,
    SceneRenderer sceneRenderer,
    SceneResolution resolution, {
    required double pixelRatio,
    required List<Rect> hiddenRects,
    required Upscaling upscaling,
  }) {
    if (upscaling == Upscaling.scale2x) {
      _paintWithScale2x(canvas, size, frame, sceneRenderer, resolution);
      return;
    }
    // One more on each side, for a layer between two art pixels.
    final artPixels = (Offset.zero & size * resolution.scale).inflate(1);
    final parts =
        Rect.fromLTRB(
          artPixels.left.floorToDouble(),
          artPixels.top.floorToDouble(),
          artPixels.right.ceilToDouble(),
          artPixels.bottom.ceilToDouble(),
        ).rectsOutside([
          for (final rect in hiddenRects) resolution.toDrawn(rect).deflate(1),
        ]);
    if (resolution.enlargement != null) {
      canvas
        ..save()
        ..clipRect(Offset.zero & size);
      sceneRenderer.paint(canvas, frame, resolution, parts: parts);
      canvas.restore();
      return;
    }
    final enlargement = pixelRatio / resolution.scale;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..saveLayer(
        null,
        Paint()
          ..imageFilter = ImageFilter.matrix(
            Matrix4.diagonal3Values(enlargement, enlargement, 1).storage,
            filterQuality: upscaling.filterQuality,
          ),
      )
      // One device pixel of the layer is one art pixel.
      ..scale(1 / pixelRatio);
    sceneRenderer.paint(canvas, frame, resolution, parts: parts);
    canvas
      ..restore()
      ..restore();
  }

  void _paintWithScale2x(
    Canvas canvas,
    Size size,
    FrameSnapshot frame,
    SceneRenderer sceneRenderer,
    SceneResolution resolution,
  ) {
    final width = (size.width * resolution.scale).ceil();
    final height = (size.height * resolution.scale).ceil();
    final recorder = PictureRecorder();
    sceneRenderer.paint(
      Canvas(recorder),
      frame,
      resolution,
      parts: [Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble())],
    );
    final picture = recorder.endRecording();
    _image?.dispose();
    final image = _image = picture.toImageSync(width, height);
    picture.dispose();
    _scale2x.setImageSampler(0, image);
    _scale2x
        .getUniformVec2('uArtSize')
        .set(width.toDouble(), height.toDouble());
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(0.5 / resolution.scale)
      ..drawRect(
        Rect.fromLTWH(0, 0, width * 2, height * 2),
        Paint()..shader = _scale2x,
      )
      ..restore();
  }

  void dispose() {
    _image?.dispose();
    _scale2x.dispose();
    _shader.dispose();
  }
}

@immutable
class _ImageKey {
  const _ImageKey({
    required this.step,
    required this.width,
    required this.height,
    required this.parts,
  });

  final int step;
  final int width;
  final int height;
  final List<Rect> parts;

  @override
  bool operator ==(Object other) =>
      other is _ImageKey &&
      other.step == step &&
      other.width == width &&
      other.height == height &&
      listEquals(other.parts, parts);

  @override
  int get hashCode => Object.hash(step, width, height, parts.length);
}
