import 'dart:async';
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

/// The art colors of the scene and of each body. Null until they are ready.
final pixelArtTablesProvider =
    NotifierProvider<PixelArtTablesNotifier, PixelArtTables?>(
      PixelArtTablesNotifier.new,
    );

class PixelArtTablesNotifier extends Notifier<PixelArtTables?> {
  @override
  PixelArtTables? build() {
    unawaited(_compute());
    return null;
  }

  Future<void> _compute() async {
    final tables = await PixelArtTables.compute();
    if (!ref.mounted) return tables.dispose();
    ref.onDispose(tables.dispose);
    state = tables;
  }
}

class PixelArtTables {
  const PixelArtTables._(this.scene, this._bodies, this.dissolve);

  static Future<PixelArtTables> compute() async =>
      PixelArtTables._(await PixelArtTable.compute(sceneRamps), {
        for (final MapEntry(key: body, value: drawn) in drawnBodies.entries)
          body: await PixelArtTable.compute(drawn.ramps),
      }, await Dissolve.compute());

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

  static Future<PixelArtTable> compute(List<Ramp> ramps) async {
    final artColorOf = artColorsOf(ramps);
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
