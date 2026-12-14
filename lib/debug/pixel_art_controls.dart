import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../scene/pixel_art/pixel_art.dart';
import '../scene/softness/section_softness.dart';
import '../space/scene_softness.dart';

class PixelArtControls extends ConsumerWidget {
  const PixelArtControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pixelArt = ref.watch(pixelArtProvider);
    final show = ref.read(pixelArtProvider.notifier).show;

    Widget slider(
      String label,
      double value, {
      required double min,
      required double max,
      int? divisions,
      required PixelArt Function(double value) change,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('$label ${value.toStringAsFixed(divisions == null ? 2 : 0)}'),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          onChanged: (value) => show(change(value)),
        ),
      ],
    );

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
          DropdownButton<PixelArtMethod>(
            value: pixelArt.method,
            isDense: true,
            isExpanded: true,
            items: [
              for (final method in PixelArtMethod.values)
                DropdownMenuItem(value: method, child: Text(method.name)),
            ],
            onChanged: (method) => show(pixelArt.copyWith(method: method)),
          ),
          DropdownButton<PixelArtPlace>(
            value: pixelArt.place,
            isDense: true,
            isExpanded: true,
            items: [
              for (final place in PixelArtPlace.values)
                DropdownMenuItem(value: place, child: Text(place.name)),
            ],
            onChanged: (place) {
              ref
                  .read(sectionSoftnessProvider)
                  .value = place == PixelArtPlace.sections
                  ? SceneSoftness.soft
                  : SceneSoftness.sharp;
              show(pixelArt.copyWith(place: place));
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
          slider(
            'Dither',
            pixelArt.ditherStrength,
            min: 0,
            max: 1,
            change: (value) => pixelArt.copyWith(ditherStrength: value),
          ),
          slider(
            'Sharpness (image only)',
            pixelArt.sharpness,
            min: 0,
            max: 2,
            change: (value) => pixelArt.copyWith(sharpness: value),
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
            'Nebula (with stars)',
            pixelArt.nebulaBrightness,
            min: 0,
            max: 2,
            change: (value) => pixelArt.copyWith(nebulaBrightness: value),
          ),
          slider(
            'Scene fps (image only)',
            pixelArt.framesPerSecond,
            min: 6,
            max: 60,
            divisions: 9,
            change: (value) => pixelArt.copyWith(framesPerSecond: value),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final effect in PixelArtEffect.values)
                _StyleButton(
                  pixelArt.effects.contains(effect)
                      ? '${effect.name}: on'
                      : effect.name,
                  onPressed: () => show(
                    pixelArt.copyWith(
                      effects: pixelArt.effects.contains(effect)
                          ? pixelArt.effects.difference({effect})
                          : {...pixelArt.effects, effect},
                    ),
                  ),
                ),
            ],
          ),
          DropdownButton<Upscaling>(
            value: pixelArt.upscaling,
            isDense: true,
            isExpanded: true,
            items: [
              for (final upscaling in Upscaling.values)
                DropdownMenuItem(value: upscaling, child: Text(upscaling.name)),
            ],
            onChanged: (upscaling) =>
                show(pixelArt.copyWith(upscaling: upscaling)),
          ),
          DropdownButton<Dither>(
            value: pixelArt.dither,
            isDense: true,
            isExpanded: true,
            items: [
              for (final dither in Dither.values)
                DropdownMenuItem(value: dither, child: Text(dither.name)),
            ],
            onChanged: (dither) => show(pixelArt.copyWith(dither: dither)),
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
