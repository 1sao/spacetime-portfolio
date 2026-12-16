import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../scene/pixel_art/pixel_art.dart';
import '../scene/pixel_art/reading_stillness.dart';
import '../scene/pixel_art/sky_palette.dart';
import '../scene/pixel_art/sky_style.dart';
import '../scene/softness/section_softness.dart';
import '../space/scene_softness.dart';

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
              _StyleButton(
                style.name,
                // The plain shapes are in the scene itself, so this style
                // cannot take turns with the sharp scene.
                onPressed: () => show(
                  style.look.copyWith(
                    place: style == PixelArtStyle.sprite
                        ? PixelArtPlace.everywhere
                        : pixelArt?.place,
                  ),
                ),
              ),
          ],
        ),
        if (pixelArt != null) ...[
          dropdown(
            'Method',
            pixelArt.method,
            PixelArtMethod.values,
            change: (method) => pixelArt.copyWith(method: method),
          ),
          dropdown(
            'Place',
            pixelArt.place,
            PixelArtPlace.values,
            change: (place) {
              ref.read(sectionSoftnessProvider).value = place == .sections
                  ? SceneSoftness.soft
                  : SceneSoftness.sharp;
              return pixelArt.copyWith(place: place);
            },
          ),
          slider(
            'Pixel size',
            pixelArt.pixelSize,
            min: 1,
            max: 8,
            divisions: 7,
            change: (value) => pixelArt.copyWith(pixelSize: value),
          ),
          dropdown(
            'Upscaling',
            pixelArt.upscaling,
            Upscaling.values,
            change: (upscaling) => pixelArt.copyWith(upscaling: upscaling),
          ),
          slider(
            'Sharpness',
            pixelArt.sharpness,
            min: 0,
            max: 2,
            isEnabled: pixelArt.method == .image,
            change: (value) => pixelArt.copyWith(sharpness: value),
          ),
          slider(
            'Scene fps',
            pixelArt.framesPerSecond,
            min: 6,
            max: 60,
            divisions: 9,
            isEnabled: pixelArt.method == .image,
            change: (value) => pixelArt.copyWith(framesPerSecond: value),
          ),
          dropdown(
            'Dither',
            pixelArt.dither,
            Dither.values,
            change: (dither) => pixelArt.copyWith(dither: dither),
          ),
          slider(
            'Strength',
            pixelArt.ditherStrength,
            min: 0,
            max: 1,
            isEnabled: pixelArt.dither != .none,
            change: (value) => pixelArt.copyWith(ditherStrength: value),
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
            'Sky',
            pixelArt.skyStyle,
            SkyStyle.values,
            isEnabled: pixelArt.effects.contains(PixelArtEffect.stars),
            change: (skyStyle) => pixelArt.copyWith(skyStyle: skyStyle),
          ),
          dropdown(
            'Sky palette',
            pixelArt.skyPalette,
            SkyPalette.values,
            isEnabled: pixelArt.skyStyle == SkyStyle.puffs,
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
          slider(
            'Twinkles/s',
            pixelArt.twinklesPerSecond,
            min: 0,
            max: 12,
            divisions: 24,
            isEnabled: pixelArt.effects.contains(PixelArtEffect.twinkling),
            change: (value) => pixelArt.copyWith(twinklesPerSecond: value),
          ),
          dropdown(
            'Reading',
            pixelArt.readingMotion,
            ReadingMotion.values,
            change: (motion) => pixelArt.copyWith(readingMotion: motion),
          ),
          slider(
            'Reading tw/s',
            pixelArt.readingTwinklesPerSecond,
            min: 0,
            max: 6,
            divisions: 12,
            isEnabled:
                pixelArt.readingMotion == .held &&
                pixelArt.effects.contains(PixelArtEffect.twinkling),
            change: (value) =>
                pixelArt.copyWith(readingTwinklesPerSecond: value),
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
