import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../scene/render/loading/scene_detail.dart';
import '../scene/render/loading/scene_shown.dart';
import '../scene/render/scene_renderer_provider.dart';

/// Draws all of the reading screen, also the parts off the screen, in the same
/// frame as the scene's first. Without this, the first scroll stutters, because
/// the browser compiles each shader when the page first draws with it.
///
/// It shows the drawing as a dot of one logical pixel. Place it under the
/// scene, which hides the dot.
class ReadingScreenWarmUp extends HookConsumerWidget {
  const ReadingScreenWarmUp({super.key, required this.readingScreenKey});

  /// The key of the [StackableRepaintBoundary].
  final GlobalKey readingScreenKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final windowSize = MediaQuery.sizeOf(context);
    final isFirstSceneFrame =
        !ref.watch(sceneRendererProvider).isLoading &&
        !ref.watch(isSceneShownProvider(SceneDetail.hole));
    // Off the web, shaders are compiled with the app.
    final isNeeded = kIsWeb && isFirstSceneFrame && !windowSize.isEmpty;
    final image = useMemoized(() {
      if (!isNeeded) return null;
      final readingScreen =
          readingScreenKey.currentContext!.findRenderObject()!
              as RenderStackableRepaintBoundary;
      return readingScreen.toStackedImageSync(
        windowSize,
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
      );
    }, [isNeeded]);
    useEffect(() => image?.dispose, [image]);
    return RawImage(image: image, width: 1, height: 1, filterQuality: .none);
  }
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
