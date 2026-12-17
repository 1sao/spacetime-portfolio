import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../../space/rgb.dart';
import '../../space/system/body_look.dart';
import '../render/shader/blank_image.dart';
import '../render/shader/image_of_pixels.dart';
import 'body_ramps.dart';
import 'crossfade.dart';
import 'pixel_art.dart';
import 'ramps.dart';

/// The images that turn the scene's colors into art colors, and fade frames
/// out pixel by pixel.
class PixelArtTables {
  const PixelArtTables(this.scene, this._bodies, this.crossfade);

  /// Tables that turn every color black, for tests that do not check the
  /// scene's colors.
  PixelArtTables.blank()
    : this(PixelArtTable._(blankImage()), const {}, Crossfade.blank());

  static Future<PixelArtTables> compute() async {
    final tables = <PixelArtTable>[];
    Future<PixelArtTable> tableOf(List<Ramp> ramps) async {
      final table = await PixelArtTable.compute(ramps);
      tables.add(table);
      return table;
    }

    try {
      return PixelArtTables(await tableOf(sceneRamps), {
        for (final MapEntry(key: look, value: ramps) in bodyRamps.entries)
          look: await tableOf(ramps),
      }, await Crossfade.compute());
    } catch (_) {
      // Dispose the tables made before the error, because nothing owns them.
      for (final table in tables) {
        table.dispose();
      }
      rethrow;
    }
  }

  final PixelArtTable scene;
  final Map<BodyLook, PixelArtTable> _bodies;
  final Crossfade crossfade;

  /// The table of the body with [look], or [scene] for a look with no ramps
  /// of its own.
  PixelArtTable ofBody(BodyLook look) => _bodies[look] ?? scene;

  void dispose() {
    scene.dispose();
    crossfade.dispose();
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

  static Future<PixelArtTable> compute(List<Ramp> ramps) =>
      of(artColorsOf(ramps));

  /// The table that gives each color the art color that [artColorOf] picks
  /// for it.
  static Future<PixelArtTable> of(int Function(Rgb color) artColorOf) async {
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
    return PixelArtTable._(
      await imageOfPixels(pixels, width: width, height: height),
    );
  }

  void dispose() => image.dispose();
}
