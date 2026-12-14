import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../../space/rgb.dart';
import '../render/sky/sky_cache.dart';

/// The site's sky as a drawing: a smooth nebula, and each bright point of the
/// sky as a small drawn star.
///
/// It is computed from the baked sky. The result is the same on every visit, so
/// a finished look can load it as an image file.
class PixelSky {
  PixelSky(this._sky);

  /// The baked sky's cells across one of this sky's cells.
  static const _detail = 3;

  static const _nebulaBlurs = [2, 4, 7];
  static const _nebulaBrightness = 0.6;

  final SkyCache _sky;
  double? _cells;
  Image? _image;

  /// Null until it is computed for [cells], the cells across a face.
  Image? imageFor(double cells) {
    if (cells != _cells) {
      _cells = cells;
      unawaited(_compute(cells.round()));
    }
    return _image;
  }

  Future<void> _compute(int cells) async {
    final baked = _sky.bake(cells * _detail.toDouble());
    final bytes = (await baked.toByteData())!.buffer.asUint8List();
    baked.dispose();
    final image = await _draw(bytes, cells).toImage(cells);
    if (cells != _cells) return image.dispose();
    _image?.dispose();
    _image = image;
  }

  static _CubeColors _draw(Uint8List baked, int cells) {
    final nebula = _CubeColors(cells);
    final peaks = _CubeColors(cells);
    final rowBytes = 3 * cells * _detail * 4;
    double light(int byte) => 2 * byte * byte / (255 * 255);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
          var (red, green, blue) = (0.0, 0.0, 0.0);
          var brightest = -1.0;
          var peak = const Rgb.gray(0);
          for (var i = 0; i < _detail * _detail; i++) {
            final column = ((face % 3) * cells + x) * _detail + i % _detail;
            final row = ((face ~/ 3) * cells + y) * _detail + i ~/ _detail;
            final start = row * rowBytes + column * 4;
            final color = Rgb(
              light(baked[start]),
              light(baked[start + 1]),
              light(baked[start + 2]),
            );
            red += color.red;
            green += color.green;
            blue += color.blue;
            if (color.sum > brightest) (brightest, peak) = (color.sum, color);
          }
          final count = _detail * _detail;
          nebula.set(face, x, y, Rgb(red / count, green / count, blue / count));
          peaks.set(face, x, y, peak);
        }
      }
    }
    var smooth = nebula;
    for (final reach in _nebulaBlurs) {
      smooth = smooth.blurred(reach);
    }
    smooth.scale(_nebulaBrightness);

    final stars = <({double contrast, int face, int x, int y, Rgb color})>[];
    for (var face = 0; face < 6; face++) {
      for (var y = 3; y < cells - 3; y++) {
        for (var x = 3; x < cells - 3; x++) {
          final color = peaks.at(face, x, y);
          var isBrightest = true;
          for (var i = 0; i < 25 && isBrightest; i++) {
            if (i == 12) continue;
            isBrightest =
                color.sum > peaks.at(face, x + i % 5 - 2, y + i ~/ 5 - 2).sum;
          }
          if (!isBrightest) continue;
          stars.add((
            contrast: color.sum - smooth.at(face, x, y).sum,
            face: face,
            x: x,
            y: y,
            color: color,
          ));
        }
      }
    }
    stars.sort((a, b) => b.contrast.compareTo(a.contrast));
    // The same share of the sky has stars on every screen size.
    final large = (cells * cells * 6 / 9000).round();
    final medium = large * 5;
    final small = large * 26;
    for (final (index, star) in stars.take(small).indexed) {
      final light = star.color.withSum(index < medium ? 2.6 : 1.3);
      smooth.set(star.face, star.x, star.y, light);
      if (index >= medium) continue;
      final arms = index < large ? 2 : 1;
      for (var arm = 1; arm <= arms; arm++) {
        final armLight = star.color.withSum(index < large ? 1.5 / arm : 0.7);
        for (final (dx, dy) in [(arm, 0), (-arm, 0), (0, arm), (0, -arm)]) {
          smooth.set(star.face, star.x + dx, star.y + dy, armLight);
        }
      }
    }
    return smooth;
  }

  void dispose() => _image?.dispose();
}

extension on Rgb {
  double get sum => red + green + blue;

  /// This hue, stronger, with the light [sum].
  Rgb withSum(double sum) {
    final gray = this.sum / 3;
    double strong(double channel) =>
        math.max(gray + (channel - gray) * 1.8, 0.0);
    final color = Rgb(strong(red), strong(green), strong(blue));
    final scale = sum / math.max(color.sum, 1e-6);
    return Rgb(color.red * scale, color.green * scale, color.blue * scale);
  }
}

/// A color for each cell of the sky's lattice (`shaders/include/sky.glsl`).
class _CubeColors {
  _CubeColors(this._cells) : _values = Float32List(_cells * _cells * 6 * 3);

  final int _cells;
  final Float32List _values;

  int _index(int face, int x, int y) => ((face * _cells + y) * _cells + x) * 3;

  Rgb at(int face, int x, int y) {
    final i = _index(face, x, y);
    return Rgb(_values[i], _values[i + 1], _values[i + 2]);
  }

  void set(int face, int x, int y, Rgb color) {
    final i = _index(face, x, y);
    _values[i] = color.red;
    _values[i + 1] = color.green;
    _values[i + 2] = color.blue;
  }

  void scale(double factor) {
    for (var i = 0; i < _values.length; i++) {
      _values[i] *= factor;
    }
  }

  /// Each cell becomes the average of the nine cells that are [reach] apart.
  _CubeColors blurred(int reach) {
    final result = _CubeColors(_cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < _cells; y++) {
        for (var x = 0; x < _cells; x++) {
          var (red, green, blue) = (0.0, 0.0, 0.0);
          for (var i = 0; i < 9; i++) {
            final index = _indexAcrossFaces(
              face,
              x + (i % 3 - 1) * reach,
              y + (i ~/ 3 - 1) * reach,
            );
            red += _values[index];
            green += _values[index + 1];
            blue += _values[index + 2];
          }
          result.set(face, x, y, Rgb(red / 9, green / 9, blue / 9));
        }
      }
    }
    return result;
  }

  /// A cell past the face's edge is on the next face, so that the nebula has no
  /// seam.
  int _indexAcrossFaces(int face, int x, int y) {
    if (x >= 0 && y >= 0 && x < _cells && y < _cells) return _index(face, x, y);
    final (normal, across, along) = _faces[face];
    double slope(int cell) =>
        math.tan((cell + 0.5 - 0.5 * _cells) * (math.pi / 2 / _cells));
    final (u, v) = (slope(x), slope(y));
    final direction = (
      normal.$1 + u * across.$1 + v * along.$1,
      normal.$2 + u * across.$2 + v * along.$2,
      normal.$3 + u * across.$3 + v * along.$3,
    );
    final size = (direction.$1.abs(), direction.$2.abs(), direction.$3.abs());
    final nextFace = size.$1 >= size.$2 && size.$1 >= size.$3
        ? (direction.$1 > 0 ? 0 : 1)
        : size.$2 >= size.$3
        ? (direction.$2 > 0 ? 2 : 3)
        : (direction.$3 > 0 ? 4 : 5);
    final (nextNormal, nextAcross, nextAlong) = _faces[nextFace];
    int cell(_Axis axis) {
      final angle = math.atan(direction.dot(axis) / direction.dot(nextNormal));
      return (angle / (math.pi / 2 / _cells) + 0.5 * _cells).floor().clamp(
        0,
        _cells - 1,
      );
    }

    return _index(nextFace, cell(nextAcross), cell(nextAlong));
  }

  /// As `sky_cache.frag` stores it: the faces in 3 columns and 2 rows, and the
  /// square root of half the light.
  Future<Image> toImage(int cells) async {
    final pixels = Uint32List(3 * cells * 2 * cells);
    int byte(double light) =>
        (math.sqrt((light / 2).clamp(0.0, 1.0)) * 255).round();
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
          final color = at(face, x, y);
          pixels[((face ~/ 3) * cells + y) * 3 * cells +
                  (face % 3) * cells +
                  x] =
              0xFF000000 |
              byte(color.blue) << 16 |
              byte(color.green) << 8 |
              byte(color.red);
        }
      }
    }
    final image = Completer<Image>();
    decodeImageFromPixels(
      pixels.buffer.asUint8List(),
      3 * cells,
      2 * cells,
      PixelFormat.rgba8888,
      image.complete,
    );
    return image.future;
  }
}

typedef _Axis = (double, double, double);

extension on _Axis {
  double dot(_Axis other) => $1 * other.$1 + $2 * other.$2 + $3 * other.$3;
}

/// `faceBasis` in `shaders/include/sky.glsl`: each face's normal, across and
/// along.
const _faces = <(_Axis, _Axis, _Axis)>[
  ((1, 0, 0), (0, 0, 1), (0, 1, 0)),
  ((-1, 0, 0), (0, 0, -1), (0, 1, 0)),
  ((0, 1, 0), (1, 0, 0), (0, 0, 1)),
  ((0, -1, 0), (1, 0, 0), (0, 0, -1)),
  ((0, 0, 1), (-1, 0, 0), (0, 1, 0)),
  ((0, 0, -1), (1, 0, 0), (0, 1, 0)),
];
