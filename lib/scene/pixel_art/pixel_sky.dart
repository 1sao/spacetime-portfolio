import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:vector_math/vector_math_64.dart';

import '../../space/rgb.dart';
import '../render/sky/sky_cache.dart';

/// The site's sky as a drawing: an image of its nebula, without stars, and a
/// list of its brightest points, which [StarLayer] draws.
///
/// It is computed from the baked sky. The result is the same on every visit and
/// every screen, so a finished look can load it as a file.
class PixelSky {
  PixelSky(this._sky);

  /// The nebula's cells across a face. It is smooth, so it needs few.
  static const nebulaCells = 96;

  /// The cells of the baked sky across one of the nebula's.
  static const _detail = 3;

  static const _nebulaBlurs = [1, 1, 2];

  static const _starCount = 5000;

  final SkyCache _sky;
  bool _isStarted = false;
  _CubeColors? _smoothSky;
  Image? _nebula;
  double? _brightness;

  /// Null until it is computed. The first call starts that. While the nebula of
  /// a new [brightness] is computed, it is the last one.
  Image? nebulaAt(double brightness) {
    if (!_isStarted) {
      _isStarted = true;
      unawaited(_compute());
    }
    if (_smoothSky case final smoothSky? when brightness != _brightness) {
      _brightness = brightness;
      unawaited(_draw(smoothSky, brightness));
    }
    return _nebula;
  }

  /// The brightest first. Empty until the nebula is computed.
  List<DrawnStar> stars = const [];

  Future<void> _compute() async {
    const cells = nebulaCells * _detail;
    final baked = _sky.bake(cells.toDouble());
    final bytes = (await baked.toByteData())!.buffer.asUint8List();
    baked.dispose();
    final sky = _CubeColors.fromImage(bytes, cells);
    var smoothSky = sky.shrunk(_detail);
    for (final reach in _nebulaBlurs) {
      smoothSky = smoothSky.blurred(reach);
    }
    stars = _findStars(sky, smoothSky);
    _smoothSky = smoothSky;
  }

  Future<void> _draw(_CubeColors smoothSky, double brightness) async {
    final image = await smoothSky.toImage(brightness);
    if (brightness != _brightness) return image.dispose();
    _nebula?.dispose();
    _nebula = image;
  }

  static List<DrawnStar> _findStars(_CubeColors sky, _CubeColors nebula) {
    final found = <({double contrast, int face, int x, int y})>[];
    for (var face = 0; face < 6; face++) {
      for (var y = 2; y < sky.cells - 2; y++) {
        for (var x = 2; x < sky.cells - 2; x++) {
          final sum = sky.sumAt(face, x, y);
          var isBrightest = true;
          for (var i = 0; i < 25 && isBrightest; i++) {
            if (i == 12) continue;
            isBrightest = sum > sky.sumAt(face, x + i % 5 - 2, y + i ~/ 5 - 2);
          }
          if (!isBrightest) continue;
          final contrast = sum - nebula.sumAt(face, x ~/ _detail, y ~/ _detail);
          found.add((contrast: contrast, face: face, x: x, y: y));
        }
      }
    }
    found.sort((a, b) => b.contrast.compareTo(a.contrast));
    return [
      for (final (index, (contrast: _, :face, :x, :y))
          in found.take(_starCount).indexed)
        DrawnStar(
          direction: sky.directionOf(face, x, y),
          isWarm: sky.at(face, x, y).red >= sky.at(face, x, y).blue,
          // Far from the place of its neighbors in the list, so that the stars
          // do not twinkle in groups.
          phase: index * 7919 % 997,
        ),
    ];
  }

  void dispose() => _nebula?.dispose();
}

class DrawnStar {
  const DrawnStar({
    required this.direction,
    required this.isWarm,
    required this.phase,
  });

  /// Of length 1, from any camera: the sky is infinitely far.
  final Vector3 direction;

  /// Orange, not blue.
  final bool isWarm;

  /// A number that makes this star twinkle at its own moments.
  final int phase;
}

/// A color for each cell of the sky's lattice (`shaders/include/sky.glsl`).
class _CubeColors {
  _CubeColors(this.cells) : _values = Float32List(cells * cells * 6 * 3);

  /// The image is as `sky_cache.frag` stores it: the faces in 3 columns and 2
  /// rows, and the square root of half the light.
  factory _CubeColors.fromImage(Uint8List bytes, int cells) {
    final colors = _CubeColors(cells);
    final rowBytes = 3 * cells * 4;
    double light(int byte) => 2 * byte * byte / (255 * 255);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
          final start =
              ((face ~/ 3) * cells + y) * rowBytes +
              ((face % 3) * cells + x) * 4;
          colors.set(
            face,
            x,
            y,
            Rgb(
              light(bytes[start]),
              light(bytes[start + 1]),
              light(bytes[start + 2]),
            ),
          );
        }
      }
    }
    return colors;
  }

  /// Across a face.
  final int cells;
  final Float32List _values;

  int _index(int face, int x, int y) => ((face * cells + y) * cells + x) * 3;

  Rgb at(int face, int x, int y) {
    final i = _index(face, x, y);
    return Rgb(_values[i], _values[i + 1], _values[i + 2]);
  }

  double sumAt(int face, int x, int y) {
    final i = _index(face, x, y);
    return _values[i] + _values[i + 1] + _values[i + 2];
  }

  void set(int face, int x, int y, Rgb color) {
    final i = _index(face, x, y);
    _values[i] = color.red;
    _values[i + 1] = color.green;
    _values[i + 2] = color.blue;
  }

  /// Each cell is the average of [factor] by [factor] of these.
  _CubeColors shrunk(int factor) {
    final result = _CubeColors(cells ~/ factor);
    final share = 1 / (factor * factor);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
          final from = _index(face, x, y);
          final to = result._index(face, x ~/ factor, y ~/ factor);
          for (var channel = 0; channel < 3; channel++) {
            result._values[to + channel] += _values[from + channel] * share;
          }
        }
      }
    }
    return result;
  }

  /// Each cell becomes the average of the nine cells that are [reach] apart.
  _CubeColors blurred(int reach) {
    final result = _CubeColors(cells);
    for (var face = 0; face < 6; face++) {
      for (var y = 0; y < cells; y++) {
        for (var x = 0; x < cells; x++) {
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

  /// The direction through the middle of a cell, of length 1.
  Vector3 directionOf(int face, int x, int y) {
    final (normal, across, along) = _faces[face];
    double slope(int cell) =>
        math.tan((cell + 0.5 - 0.5 * cells) * (math.pi / 2 / cells));
    return (normal + across * slope(x) + along * slope(y)).normalized();
  }

  /// A cell past the face's edge is on the next face, so that the nebula has no
  /// seam.
  int _indexAcrossFaces(int face, int x, int y) {
    if (x >= 0 && y >= 0 && x < cells && y < cells) return _index(face, x, y);
    final direction = directionOf(face, x, y);
    final size = direction.clone()..absolute();
    final nextFace = size.x >= size.y && size.x >= size.z
        ? (direction.x > 0 ? 0 : 1)
        : size.y >= size.z
        ? (direction.y > 0 ? 2 : 3)
        : (direction.z > 0 ? 4 : 5);
    final (normal, across, along) = _faces[nextFace];
    int cell(Vector3 axis) {
      final angle = math.atan(direction.dot(axis) / direction.dot(normal));
      return (angle / (math.pi / 2 / cells) + 0.5 * cells).floor().clamp(
        0,
        cells - 1,
      );
    }

    return _index(nextFace, cell(across), cell(along));
  }

  /// See [_CubeColors.fromImage].
  Future<Image> toImage(double brightness) async {
    final pixels = Uint32List(3 * cells * 2 * cells);
    int byte(double light) =>
        (math.sqrt((light * brightness / 2).clamp(0.0, 1.0)) * 255).round();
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

/// `faceBasis` in `shaders/include/sky.glsl`: each face's normal, across and
/// along.
final _faces = <(Vector3, Vector3, Vector3)>[
  (Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)),
  (Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)),
  (Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)),
  (Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)),
  (Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 1, 0)),
  (Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 1, 0)),
];
