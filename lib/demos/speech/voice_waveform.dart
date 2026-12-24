import 'package:material_ui/material_ui.dart';

/// Shows how loud the user's voice was, as a row of bars from left to right.
class VoiceWaveform extends StatelessWidget {
  const VoiceWaveform({super.key});

  static const _height = 84.0;
  static const _barWidth = 4.0;

  static const _barHeights = <double>[
    4, 4, 21, 21, 4, 4, 4, 27, 11, 10, 46, 48, 42, //
    40, 41, 23, 4, 18, 30, 12, 4, 4, 4, 4, 4, 4,
    4, 13, 24, 4, 11, 37, 53, 58, 31, 15, 4, 4, 4,
    4, 23, 22, 4, 33, 56, 71, 70, 50, 37, 37, 4, 4,
  ];

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _height,
    child: Row(
      mainAxisAlignment: .center,
      spacing: 2,
      children: [
        for (final barHeight in _barHeights)
          SizedBox(
            width: _barWidth,
            height: barHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ColorScheme.of(context).onSurface,
                borderRadius: .circular(_barWidth / 2),
              ),
            ),
          ),
      ],
    ),
  );
}
