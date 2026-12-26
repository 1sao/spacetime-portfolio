import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../scene/page_scroll.dart';
import '../../scene/pixel_art/pixel_art.dart';
import '../../utils/coerce.dart';
import '../pixel_panel.dart';
import '../previews.dart';
import 'portrait_images.dart';

/// The owner's photo in a square frame, in front of a sky that scrolls slower
/// than the page.
class Portrait extends ConsumerWidget {
  const Portrait({super.key, required this.maxSize});

  final double maxSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final images = ref.watch(portraitImagesProvider).value;
    return SizedBox(
      width: maxSize,
      child: AspectRatio(
        aspectRatio: 1,
        child: CustomPaint(
          painter: const PixelPanelPainter(),
          child: Padding(
            padding: const .all(PixelPanelPainter.borderWidth),
            child: Stack(
              fit: .expand,
              children: [
                if (images != null) ...[
                  _ParallaxSky(images.sky),
                  RawImage(image: images.photo, filterQuality: .medium),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ParallaxSky extends ConsumerWidget {
  const _ParallaxSky(this.image);

  final ui.Image image;

  static const _movePerScrolledPixel = 0.06;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sky = RawImage(
      image: image,
      scale: 1 / artPixelSize,
      filterQuality: .none,
    );
    final isMotionReduced = MediaQuery.disableAnimationsOf(context);
    final pageOffset = ref.watch(pageScrollControllerProvider).pageOffset;
    return ClipRect(
      // Repaint only the sky as the page scrolls. Without this, the whole
      // reading screen repaints.
      child: RepaintBoundary(
        child: OverflowBox(
          alignment: .bottomCenter,
          maxWidth: .infinity,
          maxHeight: .infinity,
          child: isMotionReduced
              ? sky
              : ValueListenableBuilder(
                  valueListenable: pageOffset,
                  builder: (context, offset, sky) => Transform.translate(
                    offset: Offset(
                      0,
                      _movePerScrolledPixel * offset.coerceAtLeast(0),
                    ),
                    child: sky,
                  ),
                  child: sky,
                ),
        ),
      ),
    );
  }
}

@ReadingPreview('Portrait')
Widget portraitPreview() => const Portrait(maxSize: 360);
