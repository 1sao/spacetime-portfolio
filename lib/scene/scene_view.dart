import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../space/frame_snapshot.dart';
import '../space/scene_softness.dart';
import '../viewport/lifecycle_resumed.dart';
import 'frame_loop.dart';
import 'framing/focal_lengths.dart';
import 'pixel_art/pixel_art.dart';
import 'pixel_art/pixel_art_renderer.dart';
import 'pixel_art/pixel_art_table.dart';
import 'pixel_art/reading_stillness.dart';
import 'remove_loading_notice.dart'
    if (dart.library.js_interop) 'remove_loading_notice_web.dart';
import 'render/loading/scene_detail.dart';
import 'render/loading/scene_shown.dart';
import 'render/opaque_surface.dart';
import 'render/rects_outside.dart';
import 'render/scene_renderer.dart';
import 'render/scene_renderer_provider.dart';
import 'render/scene_resolution.dart';
import 'softness/softness.dart';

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
    final pixelArt = ref.watch(pixelArtProvider);
    final pixelArtRenderer = pixelArt == null
        ? null
        : ref.watch(pixelArtRendererProvider).value;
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
            pixelArt,
            ref.watch(pixelArtTablesProvider),
            pixelArtRenderer,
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
    this.pixelArt,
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
  final PixelArt? pixelArt;
  final PixelArtTables? pixelArtTables;
  final PixelArtRenderer? pixelArtRenderer;
  final ValueListenable<bool> isHeldForReading;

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
    if ((pixelArt, pixelArtRenderer)
        case (final pixelArt?, final pixelArtRenderer?)
        when pixelArt.place == PixelArtPlace.everywhere || !softness.isSharp) {
      pixelArtRenderer.paint(
        canvas,
        size,
        frame,
        pixelArt,
        pixelArtTables,
        renderer,
        pixelRatio: pixelRatio,
        skyFocalLength: skyFocalLength,
        hiddenRects:
            opaqueSurfaces
                ?.rectsIn(sceneContext.findRenderObject()!)
                .toList() ??
            [],
        isHeldForReading: isHeldForReading.value,
      );
      return;
    }
    final resolution = SceneResolution(
      skyFocalLength: skyFocalLength,
      pixelRatio: pixelRatio,
      scale: scale,
      border: border,
    );
    final drawnArea = resolution.toDrawn(Offset.zero & size).inflate(border);
    // The surfaces' boxes are read after layout, so they are this frame's. The
    // blur reads as far into them as the border is wide.
    final hiddenRects =
        opaqueSurfaces
            ?.rectsIn(sceneContext.findRenderObject()!)
            .map((rect) => resolution.toDrawn(rect).deflate(border)) ??
        [];
    if (!softness.isSharp) {
      canvas.saveLayer(null, Paint()..imageFilter = softness.filter);
    }
    renderer.paint(
      canvas,
      frame,
      resolution,
      parts: drawnArea.rectsOutside(hiddenRects),
    );
    if (!softness.isSharp) canvas.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) =>
      oldDelegate.renderer != renderer ||
      oldDelegate.currentFrame != currentFrame ||
      oldDelegate.pixelRatio != pixelRatio ||
      oldDelegate.skyFocalLength != skyFocalLength ||
      oldDelegate.opaqueSurfaces != opaqueSurfaces ||
      oldDelegate.pixelArt != pixelArt ||
      oldDelegate.pixelArtTables != pixelArtTables ||
      oldDelegate.pixelArtRenderer != pixelArtRenderer ||
      oldDelegate.isHeldForReading != isHeldForReading;
}
