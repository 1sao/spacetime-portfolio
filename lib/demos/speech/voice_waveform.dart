import 'package:material_ui/material_ui.dart';

import 'speech_content.dart';

/// Shows how loud the user's voice was, as a row of bars from left to right.
/// After the first [heardBarCount] bars, only dots show.
class VoiceWaveform extends StatelessWidget {
  const VoiceWaveform({super.key, required this.heardBarCount});

  final int heardBarCount;

  static const _height = 84.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _height,
    child: Row(
      mainAxisAlignment: .center,
      spacing: 2,
      children: [
        for (final (index, barHeight)
            in SpeechContent.phrase.barHeights.indexed)
          index < heardBarCount
              ? _Bar(height: barHeight, opacity: 1)
              : const _Bar(height: _Bar.width, opacity: 0.55),
      ],
    ),
  );
}

class _Bar extends StatelessWidget {
  const _Bar({required this.height, required this.opacity});

  final double height;
  final double opacity;

  static const width = 4.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: ColorScheme.of(context).onSurface.withValues(alpha: opacity),
        borderRadius: .circular(width / 2),
      ),
    ),
  );
}
