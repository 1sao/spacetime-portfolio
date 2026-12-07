import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../space/frame_snapshot.dart';
import '../space/scene_softness.dart';
import '../viewport/lifecycle_resumed.dart';
import 'frame_loop.dart';
import 'framing/focal_lengths.dart';
import 'render/opaque_surface.dart';
import 'render/scene_assets.dart';
import 'render/scene_shader.dart';
import 'render/visible_rects.dart';
import 'softness.dart';

class SceneView extends ConsumerWidget {
  const SceneView({super.key, required this.opaqueSurfaces});

  final OpaqueSurfaceRegistry opaqueSurfaces;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentFrame = ref.watch(frameSnapshotListenableProvider);
    final isResumed = ref.watch(isLifecycleResumedProvider);
    // Browser zoom changes it, so the sky's lattice follows the zoom.
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final skyFocalLength = ref.watch(
      focalLengthsProvider.select((focalLengths) => focalLengths.sky),
    );
    return switch (ref.watch(sceneShadersProvider)) {
      AsyncData(value: final shaders) => RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ScenePainter(
            shaders,
            currentFrame,
            pixelRatio,
            skyFocalLength,
            // The page can move over a still scene with no new frame.
            isResumed ? opaqueSurfaces : null,
            context,
          ),
        ),
      ),
      AsyncLoading() => const SizedBox.expand(),
      AsyncError(:final error, :final stackTrace) => Error.throwWithStackTrace(
        error,
        stackTrace,
      ),
    };
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(
    this.shaders,
    this.currentFrame,
    this.pixelRatio,
    this.skyFocalLength,
    this.opaqueSurfaces,
    this.sceneContext,
  ) : super(repaint: currentFrame);

  final SceneShaders shaders;
  final ValueListenable<FrameSnapshot> currentFrame;
  final double pixelRatio;
  final double skyFocalLength;
  final OpaqueSurfaceRegistry? opaqueSurfaces;
  final BuildContext sceneContext;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = currentFrame.value;
    final softness = frame.softness;
    final SceneSoftness(:scale, :border) = softness;
    assert(
      size.width == frame.screen.width && size.height == frame.screen.height,
      'The scene is $size, its frame '
      '${frame.screen.width}x${frame.screen.height}.',
    );
    final drawnArea = Rect.fromLTWH(
      0,
      0,
      size.width * scale + 2 * border,
      size.height * scale + 2 * border,
    );
    // The surfaces' boxes are read after layout, so they are this frame's.
    final hiddenRects =
        opaqueSurfaces
            ?.rectsIn(sceneContext.findRenderObject()!)
            .map((rect) => rect.offset(softness)) ??
        [];
    final parts = drawnArea.visibleRects(hiddenRects).toList();
    void draw(SceneShader shader, FrameSnapshot frame, {double opacity = 1}) {
      shader.set(
        frame,
        skyFocalLength: skyFocalLength,
        pixelRatio: pixelRatio,
        scale: scale,
        border: border,
      );
      // Without antialiasing, parts that share an edge leave no seam.
      final paint = Paint()
        ..shader = shader.fragmentShader
        ..color = Color.fromRGBO(0, 0, 0, opacity)
        ..isAntiAlias = false;
      for (final part in parts) {
        canvas.drawRect(part, paint);
      }
    }

    if (!softness.isSharp) {
      canvas.saveLayer(null, Paint()..imageFilter = softness.filter);
    }
    draw(shaders.current, frame);
    if (frame.outgoingFrame case (:final frame, :final opacity)) {
      draw(shaders.outgoing, frame, opacity: opacity);
    }
    if (!softness.isSharp) canvas.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) =>
      oldDelegate.shaders != shaders ||
      oldDelegate.currentFrame != currentFrame ||
      oldDelegate.pixelRatio != pixelRatio ||
      oldDelegate.skyFocalLength != skyFocalLength ||
      oldDelegate.opaqueSurfaces != opaqueSurfaces;
}
