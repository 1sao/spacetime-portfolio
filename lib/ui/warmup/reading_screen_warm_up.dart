import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'warm_up_dot.dart';

/// Draws all of the reading screen, also the parts off the screen. Without
/// this, the first scroll stutters, because the browser compiles each shader
/// when the page first draws with it.
class ReadingScreenWarmUp extends StatelessWidget {
  const ReadingScreenWarmUp({super.key, required this.readingScreenKey});

  /// The key of the [StackableRepaintBoundary].
  final GlobalKey readingScreenKey;

  @override
  Widget build(BuildContext context) => WarmUpDot(
    drawImage: (windowSize, {required pixelRatio}) {
      final readingScreen =
          readingScreenKey.currentContext!.findRenderObject()!
              as RenderStackableRepaintBoundary;
      return readingScreen.toStackedImageSync(
        windowSize,
        pixelRatio: pixelRatio,
      );
    },
  );
}

/// A [RepaintBoundary] whose render object can also draw its child into an
/// image, as slices on top of one another.
class StackableRepaintBoundary extends SingleChildRenderObjectWidget {
  const StackableRepaintBoundary({super.key, super.child});

  @override
  RenderStackableRepaintBoundary createRenderObject(BuildContext context) =>
      RenderStackableRepaintBoundary();
}

class RenderStackableRepaintBoundary extends RenderRepaintBoundary {
  /// Cuts the last painted frame into slices of [sliceSize], in logical pixels,
  /// and draws them on top of one another at full size. Call it after the first
  /// frame.
  ///
  /// An image of the whole child can be larger than the GPU allows, and a
  /// smaller scale needs other shaders than the child does on the screen.
  ui.Image toStackedImageSync(Size sliceSize, {required double pixelRatio}) {
    assert(!sliceSize.isEmpty, 'A slice of $sliceSize never gets to the end.');
    final layer = this.layer!;
    final scene = ui.SceneBuilder()
      ..pushTransform(
        Matrix4.diagonal3Values(pixelRatio, pixelRatio, 1).storage,
      );
    // Move the child up by one more slice each time, and draw all of it. The
    // image cuts off the parts above and below the slice.
    for (
      var sliceTop = 0.0;
      sliceTop < size.height;
      sliceTop += sliceSize.height
    ) {
      scene.pushOffset(0, -sliceTop);
      layer.addChildrenToScene(scene);
      scene.pop();
    }
    final stack = scene.build();
    final imageSize = sliceSize * pixelRatio;
    final image = stack.toImageSync(
      imageSize.width.ceil(),
      imageSize.height.ceil(),
    );
    stack.dispose();
    return image;
  }
}
