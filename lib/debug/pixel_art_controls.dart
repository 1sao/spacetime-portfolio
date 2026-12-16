import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../scene/pixel_art/pixel_art.dart';
import '../scene/pixel_art/sky_palette.dart';

class PixelArtControls extends ConsumerWidget {
  const PixelArtControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pixelArt = ref.watch(pixelArtProvider);
    final show = ref.read(pixelArtProvider.notifier).show;

    Widget row(String label, List<Widget> children) => Row(
      children: [
        SizedBox(width: 68, child: Text(label)),
        ...children,
      ],
    );

    Widget slider(
      String label,
      double value, {
      required double min,
      required double max,
      int? divisions,
      bool isEnabled = true,
      required PixelArt Function(double value) change,
    }) => row(label, [
      Expanded(
        child: Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          onChanged: isEnabled ? (value) => show(change(value)) : null,
        ),
      ),
      SizedBox(
        width: 28,
        child: Text(
          value.toStringAsFixed(
            divisions == null
                ? 2
                : (max - min) / divisions % 1 == 0
                ? 0
                : 1,
          ),
          textAlign: .end,
        ),
      ),
    ]);

    Widget toggle(
      String label,
      PixelArt pixelArt,
      PixelArtEffect effect, {
      bool isEnabled = true,
    }) => row(label, [
      Checkbox(
        value: pixelArt.effects.contains(effect),
        visualDensity: .compact,
        materialTapTargetSize: .shrinkWrap,
        onChanged: isEnabled
            ? (isOn) => show(
                pixelArt.copyWith(
                  effects: isOn!
                      ? {...pixelArt.effects, effect}
                      : pixelArt.effects.difference({effect}),
                ),
              )
            : null,
      ),
    ]);

    Widget dropdown<T extends Enum>(
      String label,
      T value,
      List<T> values, {
      bool isEnabled = true,
      required PixelArt Function(T value) change,
    }) => row(label, [
      Expanded(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          isExpanded: true,
          items: [
            for (final value in values)
              DropdownMenuItem(value: value, child: Text(value.name)),
          ],
          onChanged: isEnabled ? (value) => show(change(value!)) : null,
        ),
      ),
    ]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            _StyleButton('off', onPressed: () => show(null)),
            for (final style in PixelArtStyle.values)
              _StyleButton(style.name, onPressed: () => show(style.look)),
          ],
        ),
        if (pixelArt != null) ...[
          slider(
            'Pixel size',
            pixelArt.pixelSize,
            min: 1,
            max: 8,
            divisions: 7,
            change: (value) => pixelArt.copyWith(pixelSize: value),
          ),
          slider(
            'Contrast',
            pixelArt.contrast,
            min: 0.6,
            max: 1.6,
            change: (value) => pixelArt.copyWith(contrast: value),
          ),
          slider(
            'Gamma',
            pixelArt.gamma,
            min: 0.5,
            max: 1.5,
            change: (value) => pixelArt.copyWith(gamma: value),
          ),
          slider(
            'Sky clouds',
            pixelArt.nebulaBrightness,
            min: 0,
            max: 2,
            isEnabled: pixelArt.effects.contains(PixelArtEffect.stars),
            change: (value) => pixelArt.copyWith(nebulaBrightness: value),
          ),
          slider(
            'Sky colors',
            pixelArt.skyColorfulness,
            min: 0,
            max: 1,
            isEnabled: pixelArt.effects.contains(PixelArtEffect.stars),
            change: (value) => pixelArt.copyWith(skyColorfulness: value),
          ),
          dropdown(
            'Sky palette',
            pixelArt.skyPalette,
            SkyPalette.values,
            isEnabled: pixelArt.effects.contains(PixelArtEffect.stars),
            change: (palette) => pixelArt.copyWith(skyPalette: palette),
          ),
          slider(
            'Zoom',
            pixelArt.landingZoom,
            min: 1,
            max: 1.3,
            change: (value) => pixelArt.copyWith(landingZoom: value),
          ),
          toggle('Snapping', pixelArt, .snapping),
          toggle(
            'Holding',
            pixelArt,
            .holding,
            isEnabled: pixelArt.effects.contains(PixelArtEffect.snapping),
          ),
        ],
      ],
    );
  }
}

class _StyleButton extends StatelessWidget {
  const _StyleButton(this.label, {required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onPressed,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        label,
        style: const TextStyle(decoration: TextDecoration.underline),
      ),
    ),
  );
}
