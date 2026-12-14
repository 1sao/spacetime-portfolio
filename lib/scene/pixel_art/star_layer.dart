import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../../space/frame_snapshot.dart';
import '../render/scene_resolution.dart';
import '../render/sky/sky_cache.dart';
import 'pixel_art.dart';
import 'pixel_sky.dart';
import 'star_lensing.dart';

/// Draws each star of a [PixelSky] as a few squares, behind the hole.
///
/// A star that the sky's shader draws is one or two art pixels wide, by where
/// it lies on the grid, and jumps from pixel to pixel as the camera turns. Here
/// each star keeps its shape, and moves by device pixels.
class StarLayer {
  StarLayer(this._cache, {required double pull}) : _lensing = StarLensing(pull);

  static const _twinklesPerSecond = 6;

  /// How many stars of each size the whole sky has, at a focal length of 1000.
  /// A shorter one shows more of the sky, so it gets fewer, and the screen has
  /// as many as before.
  static const _starCounts = {
    _StarSize.large: 48,
    _StarSize.medium: 210,
    _StarSize.small: 1100,
  };

  /// From dim to bright.
  static const _warm = [0xFF6E1F2B, 0xFFC4472B, 0xFFF2913D, 0xFFFFF6DC];
  static const _cool = [0xFF2F3372, 0xFF44509B, 0xFF7D9BE0, 0xFFE4F0FF];

  final SkyCache _cache;
  final StarLensing _lensing;
  final _squares = _Squares();

  bool areShownAt(SceneResolution resolution) =>
      resolution.hasEffect(PixelArtEffect.stars) &&
      _cache.pixelSky.stars.isNotEmpty;

  void paint(Canvas canvas, FrameSnapshot frame, SceneResolution resolution) {
    // The hole's layer is see-through for the stars.
    canvas.drawColor(const Color(0xFF000000), BlendMode.src);
    final FrameSnapshot(:camera, :screen) = frame;
    final enlargement = resolution.enlargement;
    // The canvas is in logical pixels if each layer grows on its own, and else
    // in art pixels.
    final artPixel = enlargement == null ? 1.0 : 1 / resolution.scale;
    final toCanvas = enlargement == null ? resolution.scale : 1.0;
    final smallestMove = enlargement == null ? 1.0 : 1 / enlargement.pixelRatio;
    double round(double value) =>
        (value / smallestMove).floorToDouble() * smallestMove;

    final target = camera.targetPixel(screen);
    final isTwinkling = resolution.hasEffect(PixelArtEffect.twinkling);
    final step = (frame.elapsedSeconds * _twinklesPerSecond).floor();
    final share = math.pow(resolution.skyFocalLength / 1000, 2);
    var lastIndex = 0;
    final lastIndices = {
      for (final MapEntry(key: size, value: count) in _starCounts.entries)
        size: lastIndex += (count * share).round(),
    };
    _squares.clear();
    for (final (index, star) in _cache.pixelSky.stars.take(lastIndex).indexed) {
      // Nothing more than 60° off the camera's axis shows.
      if (star.direction.dot(camera.forward) < 0.5) continue;
      final direction = _lensing.imageOf(
        star.direction,
        camera: camera.position,
      );
      if (direction == null) continue;
      final depth = direction.dot(camera.forward);
      if (depth < 0.1) continue;
      final zoom = camera.focalLength / depth;
      final x = target.x + direction.dot(camera.right) * zoom;
      final y = target.y - direction.dot(camera.up) * zoom;
      final reach = 3 / resolution.scale;
      if (x < -reach ||
          y < -reach ||
          x > screen.width + reach ||
          y > screen.height + reach) {
        continue;
      }
      final size = index < lastIndices[_StarSize.large]!
          ? _StarSize.large
          : index < lastIndices[_StarSize.medium]!
          ? _StarSize.medium
          : _StarSize.small;
      _addStar(
        star,
        size,
        left: round(x * toCanvas - artPixel / 2),
        top: round(y * toCanvas - artPixel / 2),
        artPixel: artPixel,
        twinkle: isTwinkling ? _twinkleOf(star, size, step) : 0,
      );
    }
    _squares.draw(canvas);
  }

  /// 1 for a moment when the star is larger, -1 when it is smaller, and 0 for
  /// most of the time.
  static int _twinkleOf(DrawnStar star, _StarSize size, int step) =>
      switch ((step + star.phase) % (size == .small ? 40 : 23)) {
        0 || 2 => 1,
        1 => size == .small ? 1 : 2,
        9 || 10 => -1,
        _ => 0,
      };

  void _addStar(
    DrawnStar star,
    _StarSize size, {
    required double left,
    required double top,
    required double artPixel,
    required int twinkle,
  }) {
    final colors = star.isWarm ? _warm : _cool;
    void cross(int arm, int color) {
      final length = (2 * arm + 1) * artPixel;
      final start = arm * artPixel;
      _squares
        ..add(left - start, top, length, artPixel, color)
        ..add(left, top - start, artPixel, length, color);
    }

    void dot(int color) => _squares.add(left, top, artPixel, artPixel, color);

    switch (size) {
      case .small:
        dot(colors[(1 + star.phase % 2 + twinkle).clamp(0, 3)]);
      case .medium:
        if (twinkle >= 2) cross(2, colors[0]);
        if (twinkle >= 0) cross(1, colors[twinkle >= 1 ? 2 : 1]);
        dot(colors[twinkle < 0 ? 2 : 3]);
      case .large:
        if (twinkle >= 0) cross(2 + twinkle, colors[0]);
        cross(twinkle < 0 ? 1 : 1 + twinkle ~/ 2, colors[2]);
        dot(colors[3]);
    }
  }
}

enum _StarSize { large, medium, small }

/// Rectangles of one color each, drawn with one call.
class _Squares {
  var _positions = Float32List(8 * 256);
  var _colors = Int32List(4 * 256);
  var _indices = _indicesFor(256);
  var _count = 0;

  static Uint16List _indicesFor(int capacity) => Uint16List.fromList([
    for (var i = 0; i < capacity; i++)
      for (final corner in const [0, 1, 2, 0, 2, 3]) i * 4 + corner,
  ]);

  void clear() => _count = 0;

  void add(double left, double top, double width, double height, int color) {
    if (_count * 8 == _positions.length) {
      final capacity = _count * 2;
      _positions = Float32List(capacity * 8)..setAll(0, _positions);
      _colors = Int32List(capacity * 4)..setAll(0, _colors);
      _indices = _indicesFor(capacity);
    }
    final (right, bottom) = (left + width, top + height);
    final i = _count * 8;
    _positions[i] = _positions[i + 6] = left;
    _positions[i + 1] = _positions[i + 3] = top;
    _positions[i + 2] = _positions[i + 4] = right;
    _positions[i + 5] = _positions[i + 7] = bottom;
    _colors.fillRange(_count * 4, _count * 4 + 4, color);
    _count++;
  }

  void draw(Canvas canvas) {
    if (_count == 0) return;
    final vertices = Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_positions, 0, _count * 8),
      colors: Int32List.sublistView(_colors, 0, _count * 4),
      indices: Uint16List.sublistView(_indices, 0, _count * 6),
    );
    canvas.drawVertices(vertices, BlendMode.dst, Paint()..isAntiAlias = false);
    vertices.dispose();
  }
}
