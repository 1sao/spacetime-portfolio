import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../scene/pixel_art/crossfade.dart';
import 'warm_up_dot.dart';

/// Draws with the shaders that the page first needs when a scroll moves the
/// scene: those of the bodies' titles and leaders as they fade, and of the
/// scene's crossfade. Without this, the first scroll stutters while the browser
/// compiles them.
// TODO: Measure on a phone how much this speeds up the first scroll, and
//  whether the loyalty app demo's cards still compile shaders during it.
class FadesWarmUp extends StatelessWidget {
  const FadesWarmUp({super.key});

  static const _imageSize = Size(60, 30);

  @override
  Widget build(BuildContext context) => WarmUpDot(
    drawImage: (_, {required pixelRatio}) {
      final crossfade = Crossfade.blank();
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..scale(pixelRatio)
        // Draw in a half-transparent layer, because the titles fade in one.
        ..saveLayer(null, Paint()..color = const Color(0x80000000));
      // Draw a convex and a concave shape, not a leader's line. Skia has a
      // shader for each, and which one it uses for the line depends on where
      // the line is on the screen.
      canvas
        ..drawPath(_convexShape, Paint())
        ..drawPath(_concaveShape, Paint());
      crossfade.apply(canvas, 0.5, artPixel: 1);
      canvas.restore();
      final picture = recorder.endRecording();
      final imageSize = _imageSize * pixelRatio;
      final image = picture.toImageSync(
        imageSize.width.ceil(),
        imageSize.height.ceil(),
      );
      picture.dispose();
      crossfade.dispose();
      return image;
    },
  );

  static Path get _convexShape => Path()
    ..moveTo(5, 5)
    ..quadraticBezierTo(15, 25, 25, 5)
    ..close();

  static Path get _concaveShape => Path()
    ..moveTo(35, 5)
    ..quadraticBezierTo(45, 25, 55, 5)
    ..quadraticBezierTo(45, 15, 35, 5)
    ..close();
}
