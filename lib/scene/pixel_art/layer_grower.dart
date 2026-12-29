import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4;

import '../render/shader/checked_uniforms.dart';
import 'art_pixel_grid.dart';

final layerGrowerProvider = FutureProvider<LayerGrower>(
  (ref) async {
    // Flutter's JavaScript build makes an image by reading all its pixels back
    // from the GPU. For an image of each layer in each frame, that takes longer
    // than drawing the scene.
    if (!kIsWasm) return const WholePixelGrower();
    return SmoothGrower(await FragmentProgram.fromAsset(grownLayerAsset));
  },
  // A shader that fails to load fails again, and a retry delays the scene.
  retry: (_, _) => null,
);

const grownLayerAsset = 'shaders/grown_layer.frag';

/// Draws a layer of the scene small, with one pixel for each art pixel, and
/// grows it to the screen, with each art pixel as a square.
abstract interface class LayerGrower {
  /// Draws [parts] of [layer] with [shader]. The parts are in art pixels.
  void draw(
    Canvas canvas,
    LayerOnGrid layer,
    List<Rect> parts,
    FragmentShader shader,
  );
}

// TODO: Measure the frame time with one saveLayer for the whole scene, against
//  one for each of its layers. They would then move together, with an
//  offGridShare of 0. Most of a frame's cost is per layer, not per art pixel.

/// Moves each layer by whole device pixels, so that no color is a blend. On a
/// screen with large device pixels, a slow layer moves in visible steps.
class WholePixelGrower implements LayerGrower {
  const WholePixelGrower();

  @override
  void draw(
    Canvas canvas,
    LayerOnGrid layer,
    List<Rect> parts,
    FragmentShader shader,
  ) {
    if (parts.isEmpty) return;
    final ArtPixelGrid(:pixelRatio, :devicePixelsPerArtPixel) = layer.grid;
    // Move by whole device pixels. Without this, rounding errors can make some
    // art pixels larger than others.
    double toWholeDevicePixels(double value) =>
        (value * pixelRatio).round() / pixelRatio;
    final factor = devicePixelsPerArtPixel.toDouble();
    final bounds = parts.bounds;
    canvas
      ..saveLayer(
        bounds.topLeft / pixelRatio & bounds.size / pixelRatio,
        Paint()
          ..imageFilter = ImageFilter.matrix(
            (Matrix4.diagonal3Values(factor, factor, 1)..setTranslationRaw(
                  toWholeDevicePixels(layer.offsetOnScreen.dx),
                  toWholeDevicePixels(layer.offsetOnScreen.dy),
                  0,
                ))
                .storage,
            filterQuality: .none,
          ),
      )
      // In the saveLayer, one device pixel is one art pixel.
      ..scale(1 / pixelRatio)
      ..drawParts(parts, shader)
      ..restore();
  }
}

/// Moves each layer by parts of a device pixel, so that a slow layer moves
/// smoothly. A device pixel where two art pixels meet blends their colors. On a
/// screen with small device pixels, draws as [WholePixelGrower].
class SmoothGrower implements LayerGrower {
  const SmoothGrower(this._program);

  final FragmentProgram _program;

  /// From this pixel ratio, the steps of [WholePixelGrower] are too small to
  /// see.
  static const _minPixelRatioForWholePixels = 2;

  @override
  void draw(
    Canvas canvas,
    LayerOnGrid layer,
    List<Rect> parts,
    FragmentShader shader,
  ) {
    final ArtPixelGrid(:pixelRatio, :devicePixelsPerArtPixel, :scale) =
        layer.grid;
    if (pixelRatio >= _minPixelRatioForWholePixels) {
      const WholePixelGrower().draw(canvas, layer, parts, shader);
      return;
    }
    final filledParts = [
      for (final part in parts)
        if (part.filledPixels case final pixels when !pixels.isEmpty) pixels,
    ];
    if (filledParts.isEmpty) return;
    final bounds = filledParts.bounds;
    final image = _imageOf(filledParts, shader, bounds);
    // Make a shader for each draw. In Skwasm, setting the uniforms of a shared
    // one for the next layer also changes the layers already drawn.
    final growShader = _program.fragmentShader();
    growShader
      ..getUniformVec2('uImageOrigin').set(bounds.left, bounds.top)
      ..getUniformVec2('uImageSize').set(bounds.width, bounds.height)
      ..getSingleUniformFloat('uDevicePixelsPerArtPixel')
          .set(devicePixelsPerArtPixel.toDouble())
      ..setImageSampler(0, image, filterQuality: .low);
    canvas
      ..save()
      ..translate(layer.offsetOnScreen.dx, layer.offsetOnScreen.dy)
      ..scale(1 / scale)
      ..drawParts(filledParts, growShader)
      ..restore();
    growShader.dispose();
    image.dispose();
  }

  /// [parts] as [shader] draws them, in an image of [bounds].
  static Image _imageOf(List<Rect> parts, FragmentShader shader, Rect bounds) {
    final recorder = PictureRecorder();
    Canvas(recorder)
      ..translate(-bounds.left, -bounds.top)
      ..drawParts(parts, shader);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      bounds.width.toInt(),
      bounds.height.toInt(),
    );
    picture.dispose();
    return image;
  }
}

extension on List<Rect> {
  Rect get bounds => reduce((all, part) => all.expandToInclude(part));
}

extension on Rect {
  /// The whole pixels that this rectangle fills without antialiasing: those
  /// with their centers in it.
  Rect get filledPixels {
    double edge(double value) => (value - 0.5).ceilToDouble();
    return .fromLTRB(edge(left), edge(top), edge(right), edge(bottom));
  }
}

extension on Canvas {
  void drawParts(Iterable<Rect> parts, FragmentShader shader) {
    // Draw without antialiasing, so that parts that share an edge leave no
    // seam.
    final paint = Paint()
      ..shader = shader
      ..isAntiAlias = false;
    for (final part in parts) {
      drawRect(part, paint);
    }
  }
}
