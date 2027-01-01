import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../reading/laser_eyes.dart';
import 'warm_up_dot.dart';

/// Draws with the shaders of [LaserEyes]. Without this, the page can stutter
/// when the eyes first light up, because the browser compiles the shaders then.
class LaserEyesWarmUp extends StatelessWidget {
  const LaserEyesWarmUp({super.key});

  // The photo beside the text is 200 to 260 wide, and the flicker makes the
  // lights a little smaller and larger.
  static const _smallPhoto = Size.square(180);
  static const _largePhoto = Size.square(300);

  @override
  Widget build(BuildContext context) => WarmUpDot(
    drawImage: (_, {required pixelRatio}) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(pixelRatio);
      // Draw the eyes half lit and fully lit, in a small and a large photo,
      // because Skia uses different shaders for them.
      for (final photoSize in [_smallPhoto, _largePhoto]) {
        for (final power in [0.5, 1.0]) {
          LaserEyesPainter(
            pupils: const [FractionalOffset.center],
            power: AlwaysStoppedAnimation(power),
            flicker: kAlwaysDismissedAnimation,
          ).paint(canvas, photoSize);
        }
      }
      final picture = recorder.endRecording();
      final imageSize = _largePhoto * pixelRatio;
      final image = picture.toImageSync(
        imageSize.width.ceil(),
        imageSize.height.ceil(),
      );
      picture.dispose();
      return image;
    },
  );
}
