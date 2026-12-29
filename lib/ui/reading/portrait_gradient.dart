import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../scene/page_scroll.dart';
import '../../scene/pixel_art/sky/sky_look.dart';
import '../../utils/coerce.dart';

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
    _Light(const Offset(-62, -80), const Size(95, 80), _warm[4]),
    _Light(const Offset(82, -170), const Size(85, 75), _cold[3]),
    _Light(const Offset(-110, -245), const Size(100, 70), _warm[3]),
    _Light(const Offset(70, -340), const Size(105, 75), _warm[4]),
    _Light(const Offset(-90, -425), const Size(90, 75), _cold[3]),
    _Light(const Offset(100, -510), const Size(100, 75), _cold[4]),
    _Light(const Offset(-80, -600), const Size(110, 75), _warm[4]),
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
      ..clipRect(Offset.zero & size)
      ..drawColor(_cold[1], .src)
      ..scale(scale);
    for (final light in _lights) {
      final center = bottomCenter + light.fromBottomCenter;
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

/// A soft ellipse of light, which fades out at twice its [radii].
class _Light {
  _Light(this.fromBottomCenter, this.radii, Color color)
    : _paint = Paint()
        ..shader = RadialGradient(
          colors: [
            for (var stop = 0; stop < _stopCount; stop++)
              color.withValues(
                alpha: _strengthAt(_reach * stop / (_stopCount - 1)),
              ),
          ],
        ).createShader(_unitCircle);

  final Offset fromBottomCenter;
  final Size radii;
  final Paint _paint;

  static const _reach = 2.0;
  static const _stopCount = 9;
  static final _unitCircle = Rect.fromCircle(center: .zero, radius: _reach);

  // Fade along a bell curve. With a straight fade, the light has a visible
  // tip and edge.
  static double _strengthAt(double distance) =>
      distance < _reach ? math.exp(-distance * distance) : 0;

  void paint(Canvas canvas, Offset center) {
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(radii.width, radii.height)
      ..drawOval(_unitCircle, _paint)
      ..restore();
  }
}
