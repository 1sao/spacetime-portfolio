import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../reading/playground/speech/speech_box.dart';
import '../reading/playground/speech/speech_box_painter.dart';
import 'warm_up_dot.dart';

/// Draws with the shaders of the frame of [SpeechBox]. Without this, the page
/// can stutter when the box first opens, because the browser compiles the
/// shaders then.
class SpeechBoxWarmUp extends StatelessWidget {
  const SpeechBoxWarmUp({super.key});

  static const _boxSize = Size(500, 150);

  @override
  Widget build(BuildContext context) => WarmUpDot(
    drawImage: (_, {required pixelRatio}) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(pixelRatio);
      SpeechBoxPainter(
        growth: kAlwaysCompleteAnimation,
        diamondRadius: 100,
      ).paint(canvas, _boxSize);
      final picture = recorder.endRecording();
      final imageSize = _boxSize * pixelRatio;
      final image = picture.toImageSync(
        imageSize.width.ceil(),
        imageSize.height.ceil(),
      );
      picture.dispose();
      return image;
    },
  );
}
