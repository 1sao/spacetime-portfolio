import 'dart:typed_data';

import '../render/sky/sky_cache.dart';
import 'sky_map.dart';

/// The site's own sky, read back from the image that `shaders/sky_cache.frag`
/// bakes.
class StarNest {
  StarNest._(this._bytes, this.light) : cells = light.cells;

  static Future<StarNest> bake(SkyCache cache, int cells) async {
    final image = cache.bake(cells.toDouble());
    // Copied, because Wasm reads a browser's array many times slower.
    final bytes = Uint8List.fromList(
      (await image.toByteData())!.buffer.asUint8List(),
    );
    image.dispose();
    final light = SkyMap(cells);
    final nest = StarNest._(bytes, light);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        var pixel = nest._pixelOf(face, 0, y);
        var index = light.indexOf(face, 0, y);
        for (var x = 0; x < cells; x++, pixel += 4, index++) {
          light.values[index] =
              _lights[bytes[pixel]] +
              _lights[bytes[pixel + 1]] +
              _lights[bytes[pixel + 2]];
        }
      }
    }
    return nest;
  }

  /// The image holds the square root of half the light.
  static final _lights = Float32List.fromList([
    for (var byte = 0; byte < 256; byte++) 2 * byte * byte / (255 * 255),
  ]);

  final Uint8List _bytes;

  /// The sum of a cell's red, green and blue light.
  final SkyMap light;

  final int cells;

  /// The image has the faces in 3 columns and 2 rows.
  int _pixelOf(int face, int x, int y) =>
      (((face ~/ 3) * cells + y) * 3 * cells + (face % 3) * cells + x) * 4;

  ({double red, double blue}) colorAt(int face, int x, int y) {
    final pixel = _pixelOf(face, x, y);
    return (red: _lights[_bytes[pixel]], blue: _lights[_bytes[pixel + 2]]);
  }
}
