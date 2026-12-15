import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:vector_math/vector_math_64.dart' show Vector2, Vector3;

import '../../space/camera/camera.dart';
import '../../space/frame_snapshot.dart';
import '../../space/system/system.dart';
import '../render/scene_resolution.dart';
import '../render/sky/sky_cache.dart';
import 'pixel_art.dart';
import 'pixel_grid.dart';
import 'sky_style.dart';
import 'star_catalog.dart';
import 'star_lensing.dart';

/// Draws each star of a [StarCatalog] as a few squares, behind the hole. When
/// the hole is drawn over the sky, it also draws the hole's jets.
///
/// A star that the sky's shader draws is one or two art pixels wide, by where
/// it lies on the grid, and jumps from pixel to pixel as the camera turns. Here
/// each star keeps its shape, and moves by device pixels.
class StarLayer {
  /// [_jetLength] is in world units.
  StarLayer(this._cache, this._jetLength, {required double pull})
    : _lensing = StarLensing(pull);

  static const _twinklesPerSecond = 6;

  final SkyCache _cache;
  final StarLensing _lensing;
  final double _jetLength;
  final _squares = _Squares();
  _View? _lastView;

  bool areShownAt(SceneResolution resolution) =>
      resolution.hasEffect(PixelArtEffect.stars) &&
      _cache.pixelSky.catalog.stars.isNotEmpty;

  void paint(Canvas canvas, FrameSnapshot frame, SceneResolution resolution) {
    // The hole's layer is see-through for the stars.
    canvas.drawColor(const Color(0xFF000000), BlendMode.src);
    final view = _View.of(
      frame,
      resolution,
      catalog: _cache.pixelSky.catalog,
      twinkleStep: resolution.hasEffect(PixelArtEffect.twinkling)
          ? (frame.elapsedSeconds * _twinklesPerSecond).floor()
          : null,
    );
    if (view != _lastView) {
      _lastView = view;
      _squares.clear();
      _StarPainter(view, _lensing.seenFrom(view.position), _squares).paint();
      if (view.hasDrawnJets) _JetPainter(view, _jetLength, _squares).paint();
    }
    _squares.draw(canvas);
  }

  void dispose() => _squares.dispose();
}

/// All that the stars' squares depend on.
@immutable
class _View {
  const _View._({
    required this.catalog,
    required this.twinkleStep,
    required this.position,
    required this.forward,
    required this.right,
    required this.up,
    required this.focalLength,
    required this.target,
    required this.width,
    required this.height,
    required this.countScale,
    required this.artPixel,
    required this.canvasScale,
    required this.smallestMove,
    required this.glide,
    required this.starStyle,
    required this.hasDrawnJets,
  });

  factory _View.of(
    FrameSnapshot frame,
    SceneResolution resolution, {
    required StarCatalog catalog,
    required int? twinkleStep,
  }) {
    final FrameSnapshot(:Camera camera, :screen) = frame;
    final enlargement = resolution.enlargement;
    return _View._(
      catalog: catalog,
      twinkleStep: twinkleStep,
      position: camera.position,
      forward: camera.forward,
      right: camera.right,
      up: camera.up,
      focalLength: camera.focalLength,
      target: camera.targetPixel(screen),
      width: screen.width,
      height: screen.height,
      countScale: math.pow(resolution.skyFocalLength / 1000, 2).toDouble(),
      artPixel: 1 / resolution.scale,
      // The canvas is in logical pixels if each layer grows on its own, and
      // else in art pixels.
      canvasScale: enlargement == null ? resolution.scale : 1,
      smallestMove: enlargement == null
          ? 1 / resolution.scale
          : 1 / enlargement.pixelRatio,
      glide: enlargement?.glide ?? 1,
      starStyle:
          resolution.pixelArt?.tables.look.skyStyle.stars ?? StarStyle.colored,
      hasDrawnJets:
          resolution.pixelArt?.tables.look.skyStyle.coveringLight != null,
    );
  }

  final StarCatalog catalog;

  /// Null if the stars do not twinkle.
  final int? twinkleStep;

  final Vector3 position;
  final Vector3 forward;
  final Vector3 right;
  final Vector3 up;
  final double focalLength;
  final Vector2 target;
  final double width;
  final double height;

  /// A shorter focal length shows more of the sky, so the sky gets fewer stars,
  /// and the screen has as many as before.
  final double countScale;

  /// In logical pixels.
  final double artPixel;

  final double canvasScale;

  /// The steps in which a star moves, in logical pixels.
  final double smallestMove;

  /// As [LayerEnlargement.glide].
  final double glide;

  final StarStyle starStyle;

  /// Whether the hole's jets are drawn here, and not by the hole's shader.
  final bool hasDrawnJets;

  @override
  bool operator ==(Object other) =>
      other is _View &&
      identical(other.catalog, catalog) &&
      other.twinkleStep == twinkleStep &&
      other.position == position &&
      other.forward == forward &&
      other.right == right &&
      other.up == up &&
      other.focalLength == focalLength &&
      other.target == target &&
      other.width == width &&
      other.height == height &&
      other.countScale == countScale &&
      other.artPixel == artPixel &&
      other.canvasScale == canvasScale &&
      other.smallestMove == smallestMove &&
      other.glide == glide &&
      other.starStyle == starStyle &&
      other.hasDrawnJets == hasDrawnJets;

  @override
  int get hashCode => Object.hash(twinkleStep, forward, target, artPixel);

  /// Where the middle square of something that lies [x] to the right and [y]
  /// up, for each unit ahead, starts, in logical pixels.
  (double left, double top) placeOf(double x, double y) {
    double round(double value) {
      final onGrid = (value / artPixel).roundToDouble() * artPixel;
      final glided = onGrid + (value - onGrid) * glide;
      // A little more, or a star on the grid can round to the move before it.
      return (glided / smallestMove + 1e-6).floorToDouble() * smallestMove;
    }

    return (
      round(target.x + x * focalLength - artPixel / 2),
      round(target.y - y * focalLength - artPixel / 2),
    );
  }
}

enum _StarSize { large, medium, small }

/// Adds the squares of one view's stars.
class _StarPainter {
  _StarPainter(this._view, this._lens, this._squares);

  /// How many stars of each size the whole sky has, at a focal length of 1000.
  static const _starCounts = {
    _StarSize.large: 45,
    _StarSize.medium: 240,
    _StarSize.small: 3600,
  };

  /// From dim to bright. The clouds add their violet to them.
  static const _colors = {
    StarColor.red: [0xFF3A1C1C, 0xFF7E3A30, 0xFFD07A52, 0xFFFFE2BC],
    StarColor.orange: [0xFF3A2818, 0xFF8A5C30, 0xFFDCA860, 0xFFFFF3D2],
    StarColor.white: [0xFF2E2E34, 0xFF6C6C70, 0xFFC4C2B8, 0xFFFFFFFF],
    StarColor.blue: [0xFF1C2A4E, 0xFF425F96, 0xFF8AB0E0, 0xFFE8F5FF],
  };

  /// Those of each small star with [StarStyle.calm].
  static const _calmColors = [0xFF1E2234, 0xFF3C4460, 0xFF8890B4, 0xFFE4EAFF];

  /// Those of every star with [StarStyle.sparkling].
  static const _sparklingColors = [
    0xFF4A2152,
    0xFFB04A8C,
    0xFFF2A2C4,
    0xFFFFFFFF,
  ];

  final _View _view;
  final Lens? _lens;
  final _Squares _squares;

  void paint() {
    final _View(:catalog, :forward, :right, :up, :countScale, :starStyle) =
        _view;
    final stars = catalog.stars;
    var count = 0;
    final [largeEnd, mediumEnd, smallEnd] = [
      for (final size in _StarSize.values)
        count +=
            (_starCounts[size]! *
                    countScale *
                    (starStyle != .colored && size == .small ? 0.5 : 1))
                .round(),
    ];

    final (middle, reach) = _screenCone;
    final lens = _lens;
    final isLensOnScreen =
        lens != null &&
        math.acos(lens.toHole.dot(middle).clamp(-1.0, 1.0)) <
            lens.reach + reach;
    for (final group in catalog.groups) {
      final isOnScreen =
          math.acos(group.direction.dot(middle).clamp(-1.0, 1.0)) <
          reach + group.reach;
      final isNearHole =
          isLensOnScreen &&
          math.acos(group.direction.dot(lens.toHole).clamp(-1.0, 1.0)) <
              lens.trueReach + group.reach;
      if (!isOnScreen && !isNearHole) continue;
      for (final index in group.indices) {
        if (index >= smallEnd) break;
        final star = stars[index];
        final size = index < largeEnd
            ? _StarSize.large
            : index < mediumEnd
            ? _StarSize.medium
            : _StarSize.small;
        // A third of the small stars are brighter than the others.
        final isDim = index > mediumEnd + (smallEnd - mediumEnd) ~/ 3;
        final direction = star.direction;
        if (isNearHole) {
          final angle = math.acos(direction.dot(lens.toHole).clamp(-1.0, 1.0));
          if (angle < lens.trueReach) {
            _addImages(star, size, lens, angle, isDim: isDim);
            continue;
          }
        }
        final depth = direction.dot(forward);
        if (depth < 0.1) continue;
        _addStar(
          star,
          size,
          direction.dot(right) / depth,
          direction.dot(up) / depth,
          isDim: isDim,
        );
      }
    }
  }

  /// The direction through the middle of the screen, and the angle from it to
  /// the farthest corner.
  (Vector3 middle, double reach) get _screenCone {
    final _View(:forward, :right, :up, :target, :width, :height) = _view;
    Vector3 through(double x, double y) =>
        (forward * _view.focalLength +
              right * (x - target.x) +
              up * (target.y - y))
          ..normalize();
    final middle = through(width / 2, height / 2);
    var reach = 0.0;
    for (final (x, y) in [
      (0.0, 0.0),
      (width, 0.0),
      (0.0, height),
      (width, height),
    ]) {
      reach = math.max(
        reach,
        math.acos(middle.dot(through(x, y)).clamp(-1, 1)),
      );
    }
    return (middle, reach);
  }

  void _addImages(
    CatalogStar star,
    _StarSize size,
    Lens lens,
    double angle, {
    required bool isDim,
  }) {
    final toHole = lens.toHole;
    final sine = math.max(math.sin(angle), 1e-6);
    final across = (star.direction - toHole * math.cos(angle)) / sine;
    final around = toHole.cross(across);
    for (final side in const [1, -1]) {
      final image = lens.imageAt(side * angle);
      if (image == null) continue;
      final (cos, sin) = (math.cos(image.angle), math.sin(image.angle));
      final stretch = sin / sine;
      // The lens makes this image smaller than the star, so it is too dim.
      if (stretch * image.stretch < 0.2) continue;
      _addArc(
        star,
        size,
        stretch: stretch,
        isDim: isDim || stretch * image.stretch < 0.6,
        directionAt: (turn) {
          final (c, s) = (math.cos(turn) * side * sin, math.sin(turn) * sin);
          return Vector3(
            toHole.x * cos + across.x * c + around.x * s,
            toHole.y * cos + across.y * c + around.y * s,
            toHole.z * cos + across.z * c + around.z * s,
          );
        },
        radius: sin,
      );
    }
  }

  /// A star that the lens stretches around the hole to [stretch] times its
  /// size. [directionAt] gives the direction at an angle around the hole from
  /// the star's middle, and [radius] is the sine of its angle from the hole.
  void _addArc(
    CatalogStar star,
    _StarSize size, {
    required double stretch,
    required bool isDim,
    required Vector3 Function(double turn) directionAt,
    required double radius,
  }) {
    final _View(:forward, :right, :up, :focalLength, :artPixel) = _view;
    final middle = directionAt(0);
    final middleDepth = middle.dot(forward);
    if (middleDepth < 0.1) return;
    final x = middle.dot(right) / middleDepth;
    final y = middle.dot(up) / middleDepth;
    final length =
        stretch *
        switch (size) {
          .small => 1.2,
          .medium => 6,
          .large => 9,
        };
    if (length < 2) return _addStar(star, size, x, y, isDim: isDim);

    final (left, top) = _placeOf(x, y);
    final colors = _colorsOf(star, size);
    final brightest = switch (size) {
      .small => isDim ? 1 : 2,
      _ => 3,
    };
    final halfTurn = math.min(
      0.5 * length * artPixel / (focalLength * radius),
      math.pi,
    );
    final steps = math.max(
      2,
      (2 * halfTurn * focalLength * radius / artPixel).ceil(),
    );
    var last = (column: 1 << 20, row: 0);
    for (var step = 0; step <= steps; step++) {
      final share = 2 * step / steps - 1;
      final direction = directionAt(share * halfTurn);
      final depth = direction.dot(forward);
      if (depth < 0.1) continue;
      final cell = (
        column: ((direction.dot(right) / depth - x) * focalLength / artPixel)
            .round(),
        row: ((y - direction.dot(up) / depth) * focalLength / artPixel).round(),
      );
      if (cell == last) continue;
      last = cell;
      final fade = share.abs() < 0.2
          ? 0
          : share.abs() < 0.55
          ? 1
          : 2;
      _addSquares(
        left + cell.column * artPixel,
        top + cell.row * artPixel,
        1,
        1,
        colors[math.max(0, brightest - fade)],
      );
    }
  }

  /// Where the middle square of a star starts, in logical pixels.
  (double left, double top) _placeOf(double x, double y) => _view.placeOf(x, y);

  /// [x] and [y] are to the right and up, for each unit ahead.
  void _addStar(
    CatalogStar star,
    _StarSize size,
    double x,
    double y, {
    required bool isDim,
  }) {
    final (left, top) = _placeOf(x, y);
    final artPixel = _view.artPixel;
    final reach = 4 * artPixel;
    if (left < -reach ||
        top < -reach ||
        left > _view.width + reach ||
        top > _view.height + reach) {
      return;
    }
    final colors = _colorsOf(star, size);
    final twinkle = _twinkleOf(star, size);

    void cross(int arm, int color) {
      final length = 2 * arm + 1;
      _addSquares(left - arm * artPixel, top, length, 1, color);
      _addSquares(left, top - arm * artPixel, 1, length, color);
    }

    void dot(int color) => _addSquares(left, top, 1, 1, color);

    // Rows of squares that make a disk.
    void disk(List<int> halfWidths, int color) {
      for (var row = 0; row < halfWidths.length; row++) {
        for (final side in row == 0 ? const [1] : const [1, -1]) {
          _addSquares(
            left - halfWidths[row] * artPixel,
            top + side * row * artPixel,
            2 * halfWidths[row] + 1,
            1,
            color,
          );
        }
      }
    }

    // Squares at the four corners of a square [reach] art pixels from the
    // middle.
    void corners(int reach, int color) {
      for (final (across, down) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
        _addSquares(
          left + across * reach * artPixel,
          top + down * reach * artPixel,
          1,
          1,
          color,
        );
      }
    }

    // A long cross with a dot past the end of each arm.
    void sparkle(int arm) {
      cross(arm, colors[1]);
      for (final (across, down) in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
        _addSquares(
          left + across * (arm + 2) * artPixel,
          top + down * (arm + 2) * artPixel,
          1,
          1,
          colors[0],
        );
      }
      cross(1, colors[2]);
      dot(colors[3]);
    }

    switch (size) {
      case .small:
        dot(colors[((isDim ? 0 : 1) + star.phase % 2 + twinkle).clamp(0, 3)]);
      case .medium when _view.starStyle == .sparkling && star.phase.isOdd:
        if (twinkle >= 1) corners(2, colors[1]);
        if (twinkle >= 0) corners(1, colors[2]);
        dot(colors[3]);
      case .large when _view.starStyle == .sparkling:
        if (star.isWide) {
          _addSquares(left - artPixel, top - artPixel, 3, 3, colors[1]);
        }
        sparkle((star.isWide ? 4 : 3) + twinkle);
      case .medium:
        if (twinkle >= 2) cross(2, colors[0]);
        if (twinkle >= 0) cross(1, colors[twinkle >= 1 ? 2 : 1]);
        dot(colors[twinkle < 0 ? 2 : 3]);
      case .large when star.isWide:
        disk(const [3, 3, 2, 1], colors[0]);
        disk(twinkle > 0 ? const [2, 2, 1] : const [2, 1, 0], colors[1]);
        cross(1, colors[2]);
        dot(colors[3]);
      case .large:
        if (twinkle >= 0) cross(2 + twinkle, colors[0]);
        cross(twinkle < 0 ? 1 : 1 + twinkle ~/ 2, colors[2]);
        dot(colors[3]);
    }
  }

  List<int> _colorsOf(CatalogStar star, _StarSize size) =>
      switch (_view.starStyle) {
        .sparkling => _sparklingColors,
        .calm when size == .small => _calmColors,
        _ => _colors[star.color]!,
      };

  /// 1 or 2 for a moment when the star is larger, -1 when it is smaller, and 0
  /// for most of the time.
  int _twinkleOf(CatalogStar star, _StarSize size) {
    final step = _view.twinkleStep;
    if (step == null) return 0;
    return switch ((step + star.phase) % (size == .small ? 40 : 23)) {
      0 || 2 => 1,
      1 => size == .small ? 1 : 2,
      9 || 10 => -1,
      _ => 0,
    };
  }

  /// [left] and [top] are in logical pixels, [columns] and [rows] in art
  /// pixels.
  void _addSquares(double left, double top, int columns, int rows, int color) {
    final _View(:artPixel, :canvasScale) = _view;
    _squares.add(
      left * canvasScale,
      top * canvasScale,
      columns * artPixel * canvasScale,
      rows * artPixel * canvasScale,
      color,
    );
  }
}

/// Adds the squares of the hole's jets: a beam along the hole's axis on each
/// side, widest near the hole, with a light core.
class _JetPainter {
  _JetPainter(this._view, this._length, this._squares);

  /// From the beam's edge to its core.
  static const _colors = [0xFF2E3A7C, 0xFF7C98E0, 0xFFDCE8FF];

  /// For each of [_colors], the beam's half width in art pixels, and how far
  /// from the hole it keeps it, as a share of its length. Past the last share,
  /// the color stops.
  static const _widths = [
    [(1, 0.3), (0, 0.55)],
    [(0, 0.35)],
    [(0, 0.12)],
  ];

  /// Where the beam starts, in world units from the hole. The hole's disk and
  /// shadow cover the beam near the hole.
  static const _start = 1.2 * holeShadowRadius;

  final _View _view;

  /// In world units.
  final double _length;
  final _Squares _squares;

  void paint() {
    final _View(
      :position,
      :forward,
      :right,
      :up,
      :focalLength,
      :artPixel,
      :width,
      :height,
      :canvasScale,
    ) = _view;
    // To the right and up, for each unit ahead.
    Vector2? slopesOf(double height) {
      final toPoint = Vector3(0, height, 0)..sub(position);
      final depth = toPoint.dot(forward);
      if (depth < 0.1) return null;
      return Vector2(toPoint.dot(right) / depth, toPoint.dot(up) / depth);
    }

    final middle = slopesOf(0);
    if (middle == null) return;
    final (left, top) = _view.placeOf(middle.x, middle.y);
    // In art pixels from the middle square, down the screen.
    Vector2? cellsAt(double height) => switch (slopesOf(height)) {
      final slopes? =>
        Vector2(slopes.x - middle.x, middle.y - slopes.y) *
            (focalLength / artPixel),
      null => null,
    };
    // The screen, in art pixels from the middle square, with one to spare.
    final columns = (-left / artPixel - 1, (width - left) / artPixel + 1);
    final rows = (-top / artPixel - 1, (height - top) / artPixel + 1);

    // A square on each row that the line from `from` to `to` crosses, or on
    // each column if it crosses more of those, with halfWidth more on each
    // side. Only those on the screen, because a close view shows a small part
    // of a beam that is many screens long.
    void addStrip(Vector2 from, Vector2 to, int halfWidth, int color) {
      final along = to - from;
      final isSteep = along.y.abs() >= along.x.abs();
      final (start, extent) = isSteep ? (from.y, along.y) : (from.x, along.x);
      final (first, last) = isSteep ? rows : columns;
      final steps = extent.abs().ceil();
      if (steps == 0) return;
      final (enter, leave) = (
        (first - start) / extent,
        (last - start) / extent,
      );
      final firstStep = (math.min(enter, leave) * steps).floor().clamp(
        0,
        steps,
      );
      final lastStep = (math.max(enter, leave) * steps).ceil().clamp(0, steps);
      for (var step = firstStep; step <= lastStep; step++) {
        final point = from + along * (step / steps);
        final (column, row) = (point.x.round(), point.y.round());
        final (wide, high) = isSteep
            ? (2 * halfWidth + 1, 1)
            : (1, 2 * halfWidth + 1);
        _squares.add(
          (left + (column - (isSteep ? halfWidth : 0)) * artPixel) *
              canvasScale,
          (top + (row - (isSteep ? 0 : halfWidth)) * artPixel) * canvasScale,
          wide * artPixel * canvasScale,
          high * artPixel * canvasScale,
          color,
        );
      }
    }

    for (final side in const [1, -1]) {
      for (final (color, widths) in _widths.indexed) {
        var fromShare = 0.0;
        for (final (halfWidth, toShare) in widths) {
          final from = cellsAt(
            side * (_start + (_length - _start) * fromShare),
          );
          final to = cellsAt(side * (_start + (_length - _start) * toShare));
          fromShare = toShare;
          if (from != null && to != null) {
            addStrip(from, to, halfWidth, _colors[color]);
          }
        }
      }
    }
  }
}

/// Rectangles of one color each, drawn with one call.
class _Squares {
  var _positions = Float32List(8 * 256);
  var _colors = Int32List(4 * 256);
  var _indices = _indicesFor(256);
  var _count = 0;
  Vertices? _vertices;

  static Uint16List _indicesFor(int capacity) => Uint16List.fromList([
    for (var i = 0; i < capacity; i++)
      for (final corner in const [0, 1, 2, 0, 2, 3]) i * 4 + corner,
  ]);

  void clear() {
    _count = 0;
    _vertices?.dispose();
    _vertices = null;
  }

  void add(double left, double top, double width, double height, int color) {
    if (_count * 8 == _positions.length) {
      // 16 bits hold the corners of no more.
      if (_count == 1 << 14) return;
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
    final vertices = _vertices ??= Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_positions, 0, _count * 8),
      colors: Int32List.sublistView(_colors, 0, _count * 4),
      indices: Uint16List.sublistView(_indices, 0, _count * 6),
    );
    canvas.drawVertices(vertices, BlendMode.dst, Paint()..isAntiAlias = false);
  }

  void dispose() => clear();
}
