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
  PixelArtLook get forScene => !hasOwnPalettes
      ? this
      : withColors(
          RampColors(
            sceneRampsAt(skyColorfulness, skyPalette),
            firstRampError: skyPalette.diskRampError,
          ),
        );

  PixelArtLook withColors(PixelArtColors colors) => (
    hasOwnPalettes: hasOwnPalettes,
    colors: colors,
    skyColorfulness: skyColorfulness,
    skyPalette: skyPalette,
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
              look.withColors(RampColors(drawn.ramps)),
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
/// Red and blue go across the image, blue in blocks of red. Green goes down.
class PixelArtTable {
  const PixelArtTable._(this.image);

  static const _steps = 32;

  final Image image;

  static Future<PixelArtTable> compute(PixelArtLook look) async {
    final artColorOf = look.matcher;
    const width = _steps * _steps;
    const height = _steps;
    final pixels = Uint32List(width * height);
    final channel = [
      for (var step = 0; step < _steps; step++)
        math.pow(step / (_steps - 1), 2.0).toDouble(),
    ];
    for (var green = 0; green < _steps; green++) {
      for (var blue = 0; blue < _steps; blue++) {
        for (var red = 0; red < _steps; red++) {
          pixels[green * width + blue * _steps + red] = artColorOf(
            Rgb(channel[red], channel[green], channel[blue]),
          );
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
    return PixelArtTable._(image);
  }

  void dispose() => image.dispose();
}
