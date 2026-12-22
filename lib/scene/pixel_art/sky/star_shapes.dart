import 'dart:math' as math;
import 'dart:ui';

/// The shapes of the medium and large stars, in one row of tiles for
/// `shaders/include/sky/pixel_stars.glsl`.
///
/// Each tile is [_maxReach] * 2 + 1 art pixels across, with the star's middle
/// in its middle. The tiles are the medium stars with even and odd phases, then
/// the large stars that are narrow and wide, each with twinkles -1, 0, 1 and 2.
///
/// The red level of an art pixel gives its tone: 1/4 is tone 0 (dim), 2/4 is
/// tone 1, 3/4 is tone 2, and 4/4 is tone 3 (bright). Level 0 means that the
/// star does not cover the art pixel.
abstract final class StarShapes {
  /// The art pixels from a star's middle to its farthest square, in the shape
  /// that reaches the farthest: a wide large star with twinkle 2.
  static const _maxReach = 8;

  static Image image() {
    const size = 2 * _maxReach + 1;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    var tile = 0;
    for (final isLarge in const [false, true]) {
      for (final isOdd in const [false, true]) {
        for (var twinkle = -1; twinkle <= 2; twinkle++) {
          for (var y = -_maxReach; y <= _maxReach; y++) {
            for (var x = -_maxReach; x <= _maxReach; x++) {
              final tone = isLarge
                  ? _largeTone(x, y, twinkle, isWide: isOdd)
                  : _mediumTone(x, y, twinkle, isOdd: isOdd);
              if (tone < 0) continue;
              final red = ((tone + 1) * 255 / 4).round();
              canvas.drawRect(
                Rect.fromLTWH(
                  (tile * size + x + _maxReach).toDouble(),
                  (y + _maxReach).toDouble(),
                  1,
                  1,
                ),
                Paint()..color = Color.fromARGB(255, red, 0, 0),
              );
            }
          }
          tile++;
        }
      }
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(tile * size, size);
    picture.dispose();
    return image;
  }

  static bool _isOnCross(int x, int y, int arm) =>
      (y == 0 && x.abs() <= arm) || (x == 0 && y.abs() <= arm);

  static int _mediumTone(int x, int y, int twinkle, {required bool isOdd}) {
    final isMiddle = x == 0 && y == 0;
    var tone = -1;
    if (isOdd) {
      if (twinkle >= 1 && x.abs() == 2 && y.abs() == 2) tone = 1;
      if (twinkle >= 0 && x.abs() == 1 && y.abs() == 1) tone = 2;
      if (isMiddle) tone = 3;
    } else {
      if (twinkle >= 2 && _isOnCross(x, y, 2)) tone = 0;
      if (twinkle >= 0 && _isOnCross(x, y, 1)) tone = twinkle >= 1 ? 2 : 1;
      if (isMiddle) tone = twinkle < 0 ? 2 : 3;
    }
    return tone;
  }

  /// A long cross with a dot past the end of each arm.
  static int _largeTone(int x, int y, int twinkle, {required bool isWide}) {
    final arm = (isWide ? 4 : 3) + twinkle;
    final reach = math.max(x.abs(), y.abs());
    var tone = -1;
    if (isWide && reach <= 1) tone = 1;
    if (_isOnCross(x, y, arm)) tone = 1;
    if (_isOnCross(x, y, arm + 2) && reach == arm + 2) tone = 0;
    if (_isOnCross(x, y, 1)) tone = 2;
    if (x == 0 && y == 0) tone = 3;
    return tone;
  }
}
