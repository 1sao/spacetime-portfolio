import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../space/rgb.dart';
import '../../space/system/body_look.dart';
import 'dissolve.dart';
import 'drawn_bodies.dart';
import 'pixel_art.dart';
import 'ramps.dart';

/// The tables of the look in [pixelArtProvider]. Null until they are ready.
/// While those of a new look are computed, they are the last ones.
final pixelArtTablesProvider =
    NotifierProvider<PixelArtTablesNotifier, PixelArtTables?>(
      PixelArtTablesNotifier.new,
    );

class PixelArtTablesNotifier extends Notifier<PixelArtTables?> {
  PixelArtTables? _tables;

  @override
  PixelArtTables? build() {
    ref
      ..listen(
        pixelArtProvider.select((pixelArt) => pixelArt?.look),
        (_, look) => look == null ? null : _compute(look),
        fireImmediately: true,
      )
      ..onDispose(() => _tables?.dispose());
    return null;
  }

  Future<void> _compute(PixelArtLook look) async {
    final tables = await PixelArtTables.compute(look);
    if (!ref.mounted || ref.read(pixelArtProvider)?.look != look) {
      tables.dispose();
      return;
    }
    final lastTables = _tables;
    state = _tables = tables;
    lastTables?.dispose();
  }
}

extension on PixelArtLook {
  /// The sky changes so slowly that a dither as wide as a planet's would cover
  /// most of it.
  PixelArtLook get forScene => !hasOwnPalettes
      ? this
      : withColors(
          RampColors(
            sceneRampsAt(skyColorfulness, skyStyle, skyPalette),
            // The hole's light without much hue goes to its ramp. A sky that
            // the hole covers has no such light, and there the preference
            // would give the sky's dark seams the hole's darkest tones.
            firstRampError: skyStyle.coveringLight == null
                ? 0.25
                : skyPalette.diskRampError,
            // That of the hole and its disk, unless the hole is drawn over
            // the sky, with hard edges as a drawn object has.
            ditheredRamps: skyStyle.coveringLight == null ? 1 : 0,
            // Without this, the hole's faintest light covers the darkest sky
            // with a checkerboard, or else with wide areas of the darkest red.
            hasHardDarkestSteps: skyStyle == .drawn,
          ),
          ditherStrength: ditherStrength * 0.5,
        );

  PixelArtLook withColors(PixelArtColors colors, {double? ditherStrength}) => (
    hasOwnPalettes: hasOwnPalettes,
    colors: colors,
    skyColorfulness: skyColorfulness,
    skyStyle: skyStyle,
    skyPalette: skyPalette,
    dither: dither,
    ditherStrength: ditherStrength ?? this.ditherStrength,
    contrast: contrast,
    saturation: saturation,
    gamma: gamma,
  );
}

class PixelArtTables {
  const PixelArtTables._(this.look, this.scene, this._bodies, this.dissolve);

  static Future<PixelArtTables> compute(PixelArtLook look) async =>
      PixelArtTables._(look, await PixelArtTable.compute(look.forScene), {
        if (look.hasOwnPalettes)
          for (final MapEntry(key: body, value: drawn) in drawnBodies.entries)
            body: await PixelArtTable.compute(
              look.withColors(
                // Give the planets hard edges between tones. With dither,
                // checkerboards cover the shapes of a planet's surface.
                RampColors(drawn.ramps, ditheredRamps: 0),
              ),
            ),
      }, await Dissolve.compute());

  final PixelArtLook look;
  final PixelArtTable scene;
  final Map<BodyLook, PixelArtTable> _bodies;
  final Dissolve dissolve;

  PixelArtTable ofBody(BodyLook look) => _bodies[look] ?? scene;

  void dispose() {
    scene.dispose();
    dissolve.dispose();
    for (final table in _bodies.values) {
      table.dispose();
    }
  }
}

/// The art color of every color, so that a shader finds it with one read.
///
/// A color has [_steps] steps for each channel, with more of them in the dark.
/// Red and blue go across the image, blue in blocks of red. Green goes down,
/// in one block for each pixel of the dither's tile.
class PixelArtTable {
  const PixelArtTable._(this.image, this.ditherSize);

  static const _steps = 32;

  final Image image;

  /// The art pixels across one tile of the dither.
  final int ditherSize;

  static Future<PixelArtTable> compute(PixelArtLook look) async {
    final artColorOf = look.matcher;
    final thresholds = look.dither.thresholds;
    const width = _steps * _steps;
    final height = _steps * thresholds.length;
    final pixels = Uint32List(width * height);
    final channel = [
      for (var step = 0; step < _steps; step++)
        math.pow(step / (_steps - 1), 2.0).toDouble(),
    ];
    for (var green = 0; green < _steps; green++) {
      for (var blue = 0; blue < _steps; blue++) {
        for (var red = 0; red < _steps; red++) {
          final artColor = artColorOf(
            Rgb(channel[red], channel[green], channel[blue]),
          );
          final index = green * width + blue * _steps + red;
          for (final (tilePixel, threshold) in thresholds.indexed) {
            pixels[index + tilePixel * _steps * width] = artColor(threshold);
          }
        }
      }
    }
    final buffer = await ImmutableBuffer.fromUint8List(
      pixels.buffer.asUint8List(),
    );
    final descriptor = ImageDescriptor.raw(
      buffer,
      width: width,
      height: height,
      pixelFormat: PixelFormat.rgba8888,
    );
    final codec = await descriptor.instantiateCodec();
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    return PixelArtTable._(image, look.dither.size);
  }

  void dispose() => image.dispose();
}
