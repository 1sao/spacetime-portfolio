import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../scene/page_scroll.dart';
import '../../scene/pixel_art/sky/sky_look.dart';
import '../../utils/coerce.dart';
import 'soft_light.dart';

/// Soft lights in the sky's colors, which scroll slower than the page.
class PortraitGradient extends ConsumerWidget {
  const PortraitGradient({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageOffset = ref.watch(pageScrollControllerProvider).pageOffset;
    final isMotionReduced = MediaQuery.disableAnimationsOf(context);
    // Repaint only the gradient as the page scrolls. Without this, the whole
    // reading screen repaints.
    return RepaintBoundary(
      child: CustomPaint(
        painter: _GradientPainter(
          pageOffset: isMotionReduced ? kAlwaysDismissedAnimation : pageOffset,
        ),
      ),
    );
  }
}

class _GradientPainter extends CustomPainter {
  _GradientPainter({required this.pageOffset}) : super(repaint: pageOffset);

  final ValueListenable<double> pageOffset;

  static const _movePerScrolledPixel = 0.25;

  /// The gradient scales with the portrait, so that a small one shows as many
  /// lights. The lights' sizes and positions are for this width.
  static const _unscaledWidth = 360.0;

  /// The lights repeat after this height, so the gradient has no end.
  static const _repeatHeight = 640.0;

  static final _lights = [
    (const Offset(-62, -80), SoftLight(const Size(95, 80), _warm[4])),
    (const Offset(82, -170), SoftLight(const Size(85, 75), _cold[3])),
    (const Offset(-110, -245), SoftLight(const Size(100, 70), _warm[3])),
    (const Offset(70, -340), SoftLight(const Size(105, 75), _warm[4])),
    (const Offset(-90, -425), SoftLight(const Size(90, 75), _cold[3])),
    (const Offset(100, -510), SoftLight(const Size(100, 75), _cold[4])),
    (const Offset(-80, -600), SoftLight(const Size(110, 75), _warm[4])),
  ];
  static final _cold = skyRamps.cold.artColors;
  static final _warm = skyRamps.warm.artColors;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _unscaledWidth;
    final moved =
        _movePerScrolledPixel * pageOffset.value.coerceAtLeast(0) / scale;
    final bottomCenter = size.bottomCenter(Offset.zero) / scale;
    canvas
      // Clip with a hard edge, which the portrait's diamond hides. Without
      // this, the first scroll in Safari stutters, because a smooth edge
      // between two pixels needs shaders that are slow to compile.
      ..clipRect(Offset.zero & size, doAntiAlias: false)
      ..drawColor(_cold[1], .src)
      ..scale(scale);
    for (final (fromBottomCenter, light) in _lights) {
      final center = bottomCenter + fromBottomCenter;
      final y = (center.dy + moved) % _repeatHeight;
      light
        ..paint(canvas, Offset(center.dx, y))
        ..paint(canvas, Offset(center.dx, y - _repeatHeight));
    }
  }

  @override
  bool shouldRepaint(_GradientPainter oldDelegate) =>
      pageOffset != oldDelegate.pageOffset;
}
