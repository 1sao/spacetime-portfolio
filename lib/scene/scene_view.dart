import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../space/frame_snapshot.dart';
import '../viewport/lifecycle_resumed.dart';
import 'frame_loop.dart';
import 'framing/focal_lengths.dart';
import 'pixel_art/pixel_art_renderer.dart';
import 'pixel_art/pixel_art_table.dart';
import 'pixel_art/reading_stillness.dart';
import 'remove_loading_notice.dart'
    if (dart.library.js_interop) 'remove_loading_notice_web.dart';
import 'render/loading/scene_detail.dart';
import 'render/loading/scene_shown.dart';
import 'render/opaque_surface.dart';
import 'render/scene_renderer.dart';
import 'render/scene_renderer_provider.dart';

class SceneView extends HookConsumerWidget {
  const SceneView({super.key, required this.opaqueSurfaces});

  final OpaqueSurfaceRegistry opaqueSurfaces;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Not ref.listen, which does not call the listener for a scene that is
    // already shown.
    useEffect(
      () => ref.listenManual(isSceneShownProvider(SceneDetail.hole), (
        _,
        isShown,
      ) {
        if (isShown) removeLoadingNotice();
      }, fireImmediately: true).close,
      const [],
    );
    final currentFrame = ref.watch(frameSnapshotListenableProvider);
    final isResumed = ref.watch(isLifecycleResumedProvider);
    // Browser zoom changes it, so the sky's lattice follows the zoom.
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final skyFocalLength = ref.watch(
      focalLengthsProvider.select((focalLengths) => focalLengths.sky),
    );
    return switch (ref.watch(sceneRendererProvider)) {
      AsyncData(value: final renderer) => RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ScenePainter(
            renderer,
            currentFrame,
            pixelRatio,
            skyFocalLength,
            // The page can move over a still scene with no new frame.
            isResumed ? opaqueSurfaces : null,
            context,
            ref.watch(pixelArtTablesProvider),
            ref.watch(pixelArtRendererProvider),
            ref.watch(readingStillnessProvider).isHeld,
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
    this.renderer,
    this.currentFrame,
    this.pixelRatio,
    this.skyFocalLength,
    this.opaqueSurfaces,
    this.sceneContext,
    this.pixelArtTables,
    this.pixelArtRenderer,
    this.isHeldForReading,
  ) : super(repaint: currentFrame);

  final SceneRenderer renderer;
  final ValueListenable<FrameSnapshot> currentFrame;
  final double pixelRatio;
  final double skyFocalLength;
  final OpaqueSurfaceRegistry? opaqueSurfaces;
  final BuildContext sceneContext;
  final PixelArtTables? pixelArtTables;
  final PixelArtRenderer pixelArtRenderer;
  final ValueListenable<bool> isHeldForReading;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = currentFrame.value;
    assert(
      size.width == frame.screen.width && size.height == frame.screen.height,
      'The scene is $size, its frame '
      '${frame.screen.width}x${frame.screen.height}.',
    );
    pixelArtRenderer.paint(
      canvas,
      size,
      frame,
      pixelArtTables,
      renderer,
      pixelRatio: pixelRatio,
      skyFocalLength: skyFocalLength,
      hiddenRects:
          opaqueSurfaces?.rectsIn(sceneContext.findRenderObject()!).toList() ??
          [],
      isHeldForReading: isHeldForReading.value,
    );
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) =>
      oldDelegate.renderer != renderer ||
      oldDelegate.currentFrame != currentFrame ||
      oldDelegate.pixelRatio != pixelRatio ||
      oldDelegate.skyFocalLength != skyFocalLength ||
      oldDelegate.opaqueSurfaces != opaqueSurfaces ||
      oldDelegate.pixelArtTables != pixelArtTables ||
      oldDelegate.pixelArtRenderer != pixelArtRenderer ||
      oldDelegate.isHeldForReading != isHeldForReading;
}
